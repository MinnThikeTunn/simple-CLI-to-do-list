import gleam/int
import gleam/io
import gleam/list
import gleam/string
import task.{type Task}

pub type Command {
  Add(String)
  List
  Complete(Int)
  Progress(Int, Int)
  Block(Int, String)
  Unblock(Int)
  Help
}

pub fn parse_command(args: List(String)) -> Command {
  case args {
    ["add", ..name_parts] -> Add(string.join(name_parts, " "))
    ["list"] -> List
    ["complete", id_str] ->
      case int.parse(id_str) {
        Ok(id) -> Complete(id)
        Error(_) -> Help
      }
    ["progress", id_str, percent_str] ->
      case int.parse(id_str), int.parse(percent_str) {
        Ok(id), Ok(percent) -> Progress(id, percent)
        _, _ -> Help
      }
    ["block", id_str, ..reason_words] ->
      case int.parse(id_str) {
        Ok(id) -> Block(id, string.join(reason_words, " "))
        Error(_) -> Help
      }
    ["unblock", id_str] ->
      case int.parse(id_str) {
        Ok(id) -> Unblock(id)
        Error(_) -> Help
      }
    ["help"] -> Help
    [] -> Help
    _ -> Help
  }
}

pub fn print_help() {
  io.println("\n Smart Task CLI")
  io.println(" ==============\n")
  io.println("Usage:")
  io.println("  gleam run -- add <name>          Add a new task")
  io.println("  gleam run -- list                 List all tasks")
  io.println("  gleam run -- complete <id>        Mark a task as completed")
  io.println("  gleam run -- progress <id> <pct>  Set task progress (0-100)")
  io.println("  gleam run -- block <id> <reason>  Block a task with a reason")
  io.println("  gleam run -- unblock <id>         Unblock a task")
  io.println("  gleam run -- help                 Show this help\n")
  io.println("Status Icons:")
  io.println("  [ ]  Pending")
  io.println("  [~]  In Progress")
  io.println("  [!]  Blocked")
  io.println("  [x]  Completed\n")
}

pub fn print_tasks(tasks: List(Task)) {
  case tasks {
    [] -> io.println("  No tasks yet. Add one with: gleam run -- add <name>")
    _ -> {
      io.println("")
      list.each(tasks, print_task)
      io.println("")
      io.println("  Total: " <> int.to_string(list.length(tasks)) <> " task(s)")
    }
  }
}

fn print_task(t: Task) {
  let icon = task.status_icon(t.status)
  let label = task.status_label(t.status)
  let id_str = int.to_string(t.id)

  io.println("  " <> icon <> " #" <> id_str <> " " <> t.name)
  io.println("       Status: " <> label)
  io.println("")
}

pub fn print_success(msg: String) {
  io.println("  OK: " <> msg)
}

pub fn print_error(msg: String) {
  io.println("  ERROR: " <> msg)
}
