# Smart Task CLI

A Gleam-based command-line task manager with persistent storage.

## Features

- **Interactive Mode** - Run `gleam run` to enter interactive CLI
- **CLI Mode** - Use `gleam run -- <command>` for one-off commands
- **Persistent Storage** - Tasks are saved to `~/.smart_tasks.json`
- **Task Status Tracking** - Pending, In Progress (0-100%), Blocked, Completed
- **Task Operations** - Add, List, Complete, Progress, Block, Unblock

## Usage

### Interactive Mode

```sh
gleam run
```

Commands:
```
add <name>          Add a new task
list                List all tasks
complete <id>       Mark task as completed
progress <id> <pct> Set progress (0-100)
block <id> <reason> Block a task
unblock <id>        Unblock a task
help                Show help
quit                Save and exit
```

Example:
```
> add Buy groceries
> add Finish project
> list
> progress 2 50
> complete 1
> quit
```

### CLI Mode

```sh
gleam run -- add "Buy groceries"
gleam run -- list
gleam run -- complete 1
gleam run -- progress 2 75
gleam run -- block 1 "Waiting for reply"
gleam run -- unblock 1
gleam run -- help
```

## Gleam Features Used

This project showcases several Gleam language features:

### Custom Types
```gleam
pub type Task {
  Task(id: Int, name: String, status: TaskStatus)
}

pub type TaskStatus {
  Pending
  InProgress(Int)
  Blocked(String)
  Completed
}
```

### Pattern Matching
```gleam
case task.status {
  Blocked(_) -> Task(..task, status: Pending)
  _ -> task
}
```

### Result Type for Error Handling
```gleam
pub fn set_progress(task: Task, percent: Int) -> Result(Task, String) {
  case percent {
    p if p < 0 || p > 100 -> Error("Progress must be between 0 and 100")
    100 -> Ok(Task(..task, status: Completed))
    _ -> Ok(Task(..task, status: InProgress(percent)))
  }
}
```

### Record Update Syntax
```gleam
Model(..model, tasks: updated)
```

### Higher-Order Functions
```gleam
list.map(tasks, fn(t) {
  case t.id {
    i if i == id -> update(t)
    _ -> t
  }
})
```

### External Functions (Erlang Interop)
```gleam
@external(erlang, "smart_task_cli_ffi", "read_file")
fn read_file(path: String) -> Result(String, Nil)
```

### Type Aliases
```gleam
import cli.{type Command, ...}
pub type Model {
  Model(next_id: Int, tasks: List(Task))
}
```

## Development

```sh
gleam run        # Run the project
gleam test       # Run the tests
gleam build      # Build the project
```

## File Location

Tasks are stored in:
- Linux/macOS: `~/.smart_tasks.json`
- Windows: `C:\Users\<username>\.smart_tasks.json`
