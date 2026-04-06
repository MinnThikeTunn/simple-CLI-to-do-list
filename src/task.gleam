import gleam/int
import gleam/list
import gleam/string

pub type TaskStatus {
  Pending
  InProgress(Int)
  Blocked(String)
  Completed
}

pub type Task {
  Task(id: Int, name: String, status: TaskStatus)
}

pub fn new_task(id: Int, name: String) -> Task {
  Task(id: id, name: name, status: Pending)
}

pub fn complete_task(task: Task) -> Task {
  Task(..task, status: Completed)
}

pub fn set_progress(task: Task, percent: Int) -> Result(Task, String) {
  case percent {
    p if p < 0 || p > 100 -> Error("Progress must be between 0 and 100")
    100 -> Ok(Task(..task, status: Completed))
    _ -> Ok(Task(..task, status: InProgress(percent)))
  }
}

pub fn block_task(task: Task, reason: String) -> Task {
  Task(..task, status: Blocked(reason))
}

pub fn unblock_task(task: Task) -> Task {
  case task.status {
    Blocked(_) -> Task(..task, status: Pending)
    _ -> task
  }
}

pub fn status_label(status: TaskStatus) -> String {
  case status {
    Pending -> "Pending"
    InProgress(p) -> "In Progress (" <> int.to_string(p) <> "%)"
    Blocked(reason) -> "Blocked: " <> reason
    Completed -> "Completed"
  }
}

pub fn status_icon(status: TaskStatus) -> String {
  case status {
    Pending -> "[ ]"
    InProgress(_) -> "[~]"
    Blocked(_) -> "[!]"
    Completed -> "[x]"
  }
}

pub fn find_task(tasks: List(Task), id: Int) -> Result(Task, String) {
  case list.find(tasks, fn(t) { t.id == id }) {
    Ok(task) -> Ok(task)
    Error(Nil) -> Error("Task with id " <> int.to_string(id) <> " not found")
  }
}

pub fn update_task(
  tasks: List(Task),
  id: Int,
  update: fn(Task) -> Task,
) -> Result(List(Task), String) {
  case find_task(tasks, id) {
    Ok(_) ->
      Ok(
        list.map(tasks, fn(t) {
          case t.id {
            i if i == id -> update(t)
            _ -> t
          }
        }),
      )
    Error(e) -> Error(e)
  }
}

pub fn task_to_json(task: Task) -> String {
  let status_json = case task.status {
    Pending -> "\"pending\""
    InProgress(p) -> "{\"in_progress\":" <> int.to_string(p) <> "}"
    Blocked(r) -> "{\"blocked\":\"" <> string.replace(r, "\"", "\\\"") <> "\"}"
    Completed -> "\"completed\""
  }
  "{\"id\":"
  <> int.to_string(task.id)
  <> ",\"name\":\""
  <> string.replace(task.name, "\"", "\\\"")
  <> "\",\"status\":"
  <> status_json
  <> "}"
}

pub fn tasks_to_json(tasks: List(Task)) -> String {
  case tasks {
    [] -> "[]"
    _ -> "[" <> string.join(list.map(tasks, task_to_json), ",") <> "]"
  }
}

pub fn load_tasks_from_json(json: String) -> #(Int, List(Task)) {
  let json = string.trim(json)
  case json {
    "[]" | "" -> #(1, [])
    _ -> {
      let json = string.replace(json, "[", "")
      let json = string.replace(json, "]", "")
      let task_jsons = string.split(json, "},")
      let tasks =
        list.map(task_jsons, fn(t) {
          let t = case string.contains(t, "}") {
            True -> t
            False -> t <> "}"
          }
          parse_task_json(t)
        })
      let valid_tasks =
        list.filter(tasks, fn(t) {
          case t {
            Ok(_) -> True
            Error(_) -> False
          }
        })
      let tasks =
        list.map(valid_tasks, fn(t) {
          case t {
            Ok(task) -> task
            Error(_) -> new_task(0, "")
          }
        })
      let tasks = list.filter(tasks, fn(t) { t.id != 0 })
      let max_id = case tasks {
        [] -> 1
        _ -> {
          list.fold(tasks, 0, fn(acc, t) {
            case t.id > acc {
              True -> t.id
              False -> acc
            }
          })
          + 1
        }
      }
      #(max_id, tasks)
    }
  }
}

fn parse_task_json(json: String) -> Result(Task, String) {
  let json = string.replace(json, "{", "")
  let json = string.replace(json, "}", "")
  let parts = string.split(json, ",")
  case parts {
    [] -> Error("Invalid JSON")
    _ -> {
      let id = case list.find(parts, fn(p) { string.contains(p, "\"id\"") }) {
        Ok(p) -> {
          case string.split(p, ":") {
            [_, v] -> int.parse(string.trim(v))
            _ -> Error(Nil)
          }
        }
        Error(_) -> Error(Nil)
      }
      let name = case
        list.find(parts, fn(p) { string.contains(p, "\"name\"") })
      {
        Ok(p) -> {
          case string.split(p, ":") {
            [_, v] -> Ok(string.trim(string.replace(v, "\"", "")))
            _ -> Error(Nil)
          }
        }
        Error(_) -> Error(Nil)
      }
      let status = case
        list.find(parts, fn(p) { string.contains(p, "\"status\"") })
      {
        Ok(p) -> {
          case string.split(p, ":") {
            [_, v] -> parse_status_json(string.trim(v))
            _ -> Error("Invalid status")
          }
        }
        Error(_) -> Error("No status")
      }
      case id, name, status {
        Ok(i), Ok(n), Ok(s) -> Ok(Task(id: i, name: n, status: s))
        _, _, _ -> Error("Failed to parse task")
      }
    }
  }
}

fn parse_status_json(json: String) -> Result(TaskStatus, String) {
  case string.trim(json) {
    "\"pending\"" -> Ok(Pending)
    "\"completed\"" -> Ok(Completed)
    s -> {
      case string.contains(s, "in_progress") {
        True -> {
          case string.split(s, ":") {
            [_, rest] -> {
              let num_str = string.trim(string.replace(rest, "}", ""))
              case int.parse(num_str) {
                Ok(p) -> Ok(InProgress(p))
                Error(_) -> Error("Invalid progress value")
              }
            }
            _ -> Error("Invalid in_progress format")
          }
        }
        False -> {
          case string.contains(s, "blocked") {
            True -> {
              case string.split(s, ":") {
                [_, rest] -> {
                  let reason = string.trim(string.replace(rest, "}", ""))
                  let reason = string.replace(reason, "\"", "")
                  Ok(Blocked(reason))
                }
                _ -> Error("Invalid blocked format")
              }
            }
            False -> Error("Unknown status")
          }
        }
        False -> Error("Unknown status")
      }
    }
  }
}
