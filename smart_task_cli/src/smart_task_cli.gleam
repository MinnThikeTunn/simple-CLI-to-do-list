import cli.{type Command, Add, Block, Complete, Help, List, Progress, Unblock}
import gleam/bit_array
import gleam/int
import gleam/io
import gleam/list
import gleam/string
import task.{type Task}

pub type Model {
  Model(next_id: Int, tasks: List(Task))
}

@external(erlang, "smart_task_cli_ffi", "read_file")
fn read_file(path: String) -> Result(String, Nil)

@external(erlang, "smart_task_cli_ffi", "write_file")
fn write_file(path: String, content: String) -> Result(Nil, Nil)

@external(erlang, "smart_task_cli_ffi", "get_tasks_path")
fn get_tasks_path() -> String

fn initial_model(tasks: List(Task), next_id: Int) -> Model {
  Model(next_id: next_id, tasks: tasks)
}

fn save_tasks(tasks: List(Task)) -> Nil {
  let json = task.tasks_to_json(tasks)
  let path = get_tasks_path()
  case write_file(path, json) {
    Ok(_) -> io.println("Tasks saved.")
    Error(_) -> io.println("Failed to save tasks.")
  }
}

fn load_tasks() -> #(Int, List(Task)) {
  let path = get_tasks_path()
  io.println("Loading from: " <> path)
  case read_file(path) {
    Ok(content) -> {
      io.println("Loaded content: [" <> string.slice(content, 0, 30) <> "]")
      case content {
        "[]" -> #(1, [])
        _ -> task.load_tasks_from_json(content)
      }
    }
    Error(_) -> #(1, [])
  }
}

fn add_task(model: Model, name: String) -> Model {
  case string.trim(name) {
    "" -> {
      cli.print_error("Task name cannot be empty")
      model
    }
    trimmed -> {
      let new = task.new_task(model.next_id, trimmed)
      Model(next_id: model.next_id + 1, tasks: list.append(model.tasks, [new]))
    }
  }
}

fn complete_task(model: Model, id: Int) -> Model {
  case task.update_task(model.tasks, id, task.complete_task) {
    Ok(updated) -> {
      cli.print_success("Task #" <> int.to_string(id) <> " marked as completed")
      Model(..model, tasks: updated)
    }
    Error(e) -> {
      cli.print_error(e)
      model
    }
  }
}

fn set_progress(model: Model, id: Int, percent: Int) -> Model {
  case task.find_task(model.tasks, id) {
    Ok(found_task) ->
      case task.set_progress(found_task, percent) {
        Ok(_) -> {
          let updated =
            list.map(model.tasks, fn(t) {
              case t.id {
                i if i == id ->
                  case task.set_progress(t, percent) {
                    Ok(updated_task) -> updated_task
                    Error(_) -> t
                  }
                _ -> t
              }
            })
          cli.print_success(
            "Task #"
            <> int.to_string(id)
            <> " progress set to "
            <> int.to_string(percent)
            <> "%",
          )
          Model(..model, tasks: updated)
        }
        Error(e) -> {
          cli.print_error(e)
          model
        }
      }
    Error(e) -> {
      cli.print_error(e)
      model
    }
  }
}

fn block_task(model: Model, id: Int, reason: String) -> Model {
  case task.update_task(model.tasks, id, fn(t) { task.block_task(t, reason) }) {
    Ok(updated) -> {
      cli.print_success("Task #" <> int.to_string(id) <> " blocked: " <> reason)
      Model(..model, tasks: updated)
    }
    Error(e) -> {
      cli.print_error(e)
      model
    }
  }
}

fn unblock_task(model: Model, id: Int) -> Model {
  case task.update_task(model.tasks, id, task.unblock_task) {
    Ok(updated) -> {
      cli.print_success("Task #" <> int.to_string(id) <> " unblocked")
      Model(..model, tasks: updated)
    }
    Error(e) -> {
      cli.print_error(e)
      model
    }
  }
}

fn run_command(model: Model, command: Command) -> Model {
  case command {
    Add(name) -> add_task(model, name)
    List -> {
      cli.print_tasks(model.tasks)
      model
    }
    Complete(id) -> complete_task(model, id)
    Progress(id, percent) -> set_progress(model, id, percent)
    Block(id, reason) -> block_task(model, id, reason)
    Unblock(id) -> unblock_task(model, id)
    Help -> {
      cli.print_help()
      model
    }
  }
}

@external(erlang, "smart_task_cli_ffi", "read_line")
fn read_line(prompt: String) -> Result(String, Nil)

fn run_loop(model: Model) -> Model {
  io.println("")
  let input = case read_line("> ") {
    Ok(line) -> {
      case line == "" {
        True -> ""
        False -> string.trim(line)
      }
    }
    Error(_) -> ""
  }
  case input {
    "quit" | "exit" -> {
      io.println("Goodbye!")
      save_tasks(model.tasks)
      model
    }
    _ -> {
      let parts = string.split(input, " ")
      let command = cli.parse_command(parts |> list.filter(fn(s) { s != "" }))
      let model = run_command(model, command)
      run_loop(model)
    }
  }
}

pub fn main() {
  let args = command_line_arguments()
  let #(next_id, tasks) = load_tasks()

  case args {
    [] -> {
      io.println("\n Smart Task CLI - Interactive Mode")
      io.println(" ===================================\n")
      io.println(
        "Commands: add, list, complete, progress, block, unblock, help, quit\n",
      )
      let model = initial_model(tasks, next_id)
      run_loop(model)
      Nil
    }
    _ -> {
      let command = cli.parse_command(args)
      case command {
        Help -> {
          cli.print_help()
          Nil
        }
        List -> {
          let model = initial_model(tasks, next_id)
          cli.print_tasks(model.tasks)
          Nil
        }
        Add(name) -> {
          let model = initial_model(tasks, next_id)
          let updated = add_task(model, name)
          save_tasks(updated.tasks)
          Nil
        }
        Complete(id) -> {
          let model = initial_model(tasks, next_id)
          let updated = complete_task(model, id)
          save_tasks(updated.tasks)
          Nil
        }
        Progress(id, percent) -> {
          let model = initial_model(tasks, next_id)
          let updated = set_progress(model, id, percent)
          save_tasks(updated.tasks)
          Nil
        }
        Block(id, reason) -> {
          let model = initial_model(tasks, next_id)
          let updated = block_task(model, id, reason)
          save_tasks(updated.tasks)
          Nil
        }
        Unblock(id) -> {
          let model = initial_model(tasks, next_id)
          let updated = unblock_task(model, id)
          save_tasks(updated.tasks)
          Nil
        }
      }
    }
  }
}

@external(erlang, "smart_task_cli_ffi", "get_args")
fn erlang_args() -> List(BitArray)

fn command_line_arguments() -> List(String) {
  let erlang_args = erlang_args()
  list.map(erlang_args, fn(a) {
    case bit_array.to_string(a) {
      Ok(s) -> s
      Error(_) -> ""
    }
  })
}
