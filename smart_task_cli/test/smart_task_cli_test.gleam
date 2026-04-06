import gleeunit
import gleeunit/should
import task.{Pending, InProgress, Blocked, Completed}

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn new_task_is_pending_test() {
  let t = task.new_task(1, "Learn Gleam")
  t.id |> should.equal(1)
  t.name |> should.equal("Learn Gleam")
  t.status |> should.equal(Pending)
}

pub fn complete_task_test() {
  let t = task.new_task(1, "Learn Gleam")
  let done = task.complete_task(t)
  done.status |> should.equal(Completed)
  done.id |> should.equal(t.id)
  done.name |> should.equal(t.name)
}

pub fn set_progress_valid_test() {
  let t = task.new_task(1, "Build CLI")
  let assert Ok(updated) = task.set_progress(t, 45)
  let assert InProgress(p) = updated.status
  p |> should.equal(45)
}

pub fn set_progress_at_zero_test() {
  let t = task.new_task(1, "Build CLI")
  let assert Ok(updated) = task.set_progress(t, 0)
  let assert InProgress(0) = updated.status
  True |> should.equal(True)
}

pub fn set_progress_at_100_becomes_completed_test() {
  let t = task.new_task(1, "Build CLI")
  let assert Ok(updated) = task.set_progress(t, 100)
  updated.status |> should.equal(Completed)
}

pub fn set_progress_negative_is_error_test() {
  let t = task.new_task(1, "Build CLI")
  let result = task.set_progress(t, -1)
  let assert Error(_) = result
}

pub fn set_progress_over_100_is_error_test() {
  let t = task.new_task(1, "Build CLI")
  let result = task.set_progress(t, 101)
  let assert Error(_) = result
}

pub fn block_task_test() {
  let t = task.new_task(1, "Write tests")
  let blocked = task.block_task(t, "waiting for code review")
  let assert Blocked(reason) = blocked.status
  reason |> should.equal("waiting for code review")
}

pub fn unblock_blocked_task_test() {
  let t = task.new_task(1, "Write tests")
  let blocked = task.block_task(t, "waiting")
  let unblocked = task.unblock_task(blocked)
  unblocked.status |> should.equal(Pending)
}

pub fn unblock_non_blocked_task_stays_same_test() {
  let t = task.new_task(1, "Write tests")
  let result = task.unblock_task(t)
  result.status |> should.equal(Pending)
}

pub fn unblock_completed_task_stays_completed_test() {
  let t = task.new_task(1, "Write tests")
  let done = task.complete_task(t)
  let result = task.unblock_task(done)
  result.status |> should.equal(Completed)
}

pub fn unblock_in_progress_task_stays_same_test() {
  let t = task.new_task(1, "Write tests")
  let assert Ok(in_prog) = task.set_progress(t, 50)
  let result = task.unblock_task(in_prog)
  let assert InProgress(50) = result.status
}

pub fn status_label_pending_test() {
  task.status_label(Pending) |> should.equal("Pending")
}

pub fn status_label_in_progress_test() {
  task.status_label(InProgress(75)) |> should.equal("In Progress (75%)")
}

pub fn status_label_blocked_test() {
  task.status_label(Blocked("no time")) |> should.equal("Blocked: no time")
}

pub fn status_label_completed_test() {
  task.status_label(Completed) |> should.equal("Completed")
}

pub fn status_icon_pending_test() {
  task.status_icon(Pending) |> should.equal("[ ]")
}

pub fn status_icon_in_progress_test() {
  task.status_icon(InProgress(30)) |> should.equal("[~]")
}

pub fn status_icon_blocked_test() {
  task.status_icon(Blocked("reason")) |> should.equal("[!]")
}

pub fn status_icon_completed_test() {
  task.status_icon(Completed) |> should.equal("[x]")
}

pub fn find_task_exists_test() {
  let tasks = [
    task.new_task(1, "A"),
    task.new_task(2, "B"),
    task.new_task(3, "C"),
  ]
  let assert Ok(t) = task.find_task(tasks, 2)
  t.name |> should.equal("B")
}

pub fn find_task_missing_test() {
  let tasks = [task.new_task(1, "A")]
  let assert Error(_) = task.find_task(tasks, 99)
}

pub fn update_task_exists_test() {
  let tasks = [task.new_task(1, "A"), task.new_task(2, "B")]
  let assert Ok(updated) = task.update_task(tasks, 1, task.complete_task)
  let assert [first, ..] = updated
  first.status |> should.equal(Completed)
}

pub fn update_task_missing_test() {
  let tasks = [task.new_task(1, "A")]
  let assert Error(_) = task.update_task(tasks, 99, task.complete_task)
}
