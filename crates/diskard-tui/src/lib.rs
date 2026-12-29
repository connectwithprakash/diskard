pub mod app;
pub mod components;
pub mod event;
pub mod tui;

use app::{App, AppMode};
use crossterm::event::{KeyCode, KeyEventKind, KeyModifiers};
use diskard_core::cleaner::{self, DeleteMode};
use diskard_core::finding::Finding;
use diskard_core::size::format_bytes;
use ratatui::layout::{Constraint, Layout};
use std::io;
use std::time::Duration;

/// Run the interactive TUI with the given findings.
pub fn run(findings: Vec<Finding>) -> io::Result<()> {
    if findings.is_empty() {
        println!("No matching items found.");
        return Ok(());
    }

    struct Restore;
    impl Drop for Restore {
        fn drop(&mut self) {
            let _ = tui::restore();
        }
    }
    let mut terminal = tui::init()?;
    let restore = Restore;
    let mut app = App::new(findings);

    loop {
        // Draw
        terminal.draw(|frame| {
            let area = frame.area();

            // Main layout: header + results + status bar
            let chunks = Layout::vertical([
                Constraint::Length(5),
                Constraint::Min(5),
                Constraint::Length(1),
            ])
            .split(area);

            // Disk summary header
            components::header::render(frame, chunks[0], &app);

            // Main content area
            if app.mode == AppMode::DrillDown {
                if let Some(ref state) = app.drill_down {
                    components::drilldown::render(frame, chunks[1], state);
                }
            } else {
                components::results::render(frame, chunks[1], &app);
            }

            // Status bar
            let status = if let Some(ref msg) = app.status_message {
                msg.clone()
            } else if app.mode == AppMode::DrillDown || app.mode == AppMode::ConfirmDrillDown {
                " ↑↓/jk: navigate | Space: toggle | a: all | d: Trash | l/→/Enter: open | h/←: back | Esc/q: exit".to_string()
            } else {
                " ↑↓/jk: navigate | Space: toggle | a: all | l/→: inspect | Enter: Trash | ?: help | q: quit"
                    .to_string()
            };
            let status_bar = ratatui::widgets::Paragraph::new(status)
                .style(ratatui::style::Style::default().bg(ratatui::style::Color::DarkGray));
            frame.render_widget(status_bar, chunks[2]);

            // Overlays
            if app.mode == AppMode::Confirm || app.mode == AppMode::ConfirmDrillDown {
                components::confirm::render(frame, area, &app);
            }
            if app.show_help {
                components::help::render(frame, area);
            }
        })?;

        if app.should_quit {
            break;
        }

        // Handle events
        let Some(evt) = event::poll(Duration::from_millis(100)) else {
            return Err(io::Error::other("Terminal input failed"));
        };
        {
            match evt {
                event::Event::Key(key) if key.kind == KeyEventKind::Press => {
                    app.status_message = None;

                    // Ctrl+C always quits
                    if key.modifiers.contains(KeyModifiers::CONTROL)
                        && key.code == KeyCode::Char('c')
                    {
                        app.should_quit = true;
                        continue;
                    }

                    match app.mode {
                        AppMode::Browse => match key.code {
                            KeyCode::Char('q') | KeyCode::Esc => app.should_quit = true,
                            KeyCode::Char('j') | KeyCode::Down => app.move_down(),
                            KeyCode::Char('k') | KeyCode::Up => app.move_up(),
                            KeyCode::Char(' ') => app.toggle_selected(),
                            KeyCode::Char('a') => app.select_all(),
                            KeyCode::Char('?') => app.show_help = !app.show_help,
                            KeyCode::Char('l') | KeyCode::Right => app.enter_drill_down(),
                            KeyCode::Enter => {
                                if app.checked_count() > 0 {
                                    app.mode = AppMode::Confirm;
                                } else {
                                    app.status_message =
                                        Some(" No items selected. Use Space to select.".into());
                                }
                            }
                            _ => {}
                        },
                        AppMode::DrillDown => match key.code {
                            KeyCode::Char('j') | KeyCode::Down => {
                                if let Some(ref mut state) = app.drill_down {
                                    state.move_down();
                                }
                            }
                            KeyCode::Char('k') | KeyCode::Up => {
                                if let Some(ref mut state) = app.drill_down {
                                    state.move_up();
                                }
                            }
                            KeyCode::Char(' ') => {
                                if let Some(ref mut state) = app.drill_down {
                                    state.toggle_selected();
                                }
                            }
                            KeyCode::Char('a') => {
                                if let Some(ref mut state) = app.drill_down {
                                    state.select_all();
                                }
                            }
                            KeyCode::Char('d') => {
                                if let Some(ref state) = app.drill_down {
                                    if state.checked_count() > 0 {
                                        app.mode = AppMode::ConfirmDrillDown;
                                    } else {
                                        app.status_message =
                                            Some(" No items selected. Use Space to select.".into());
                                    }
                                }
                            }
                            KeyCode::Char('l') | KeyCode::Right | KeyCode::Enter => {
                                if let Some(ref mut state) = app.drill_down {
                                    if !state.drill_into() {
                                        let is_file = state
                                            .entries
                                            .get(state.selected)
                                            .is_some_and(|e| !e.is_dir);
                                        app.status_message = Some(if is_file {
                                            " Not a directory.".into()
                                        } else {
                                            " Cannot read directory.".into()
                                        });
                                    }
                                }
                            }
                            KeyCode::Char('h') | KeyCode::Left => {
                                if let Some(ref mut state) = app.drill_down {
                                    if !state.go_back() {
                                        app.exit_drill_down();
                                    }
                                }
                            }
                            KeyCode::Esc | KeyCode::Char('q') => {
                                app.exit_drill_down();
                            }
                            _ => {}
                        },
                        AppMode::ConfirmDrillDown => match key.code {
                            KeyCode::Char('y') | KeyCode::Enter => {
                                if let Some(ref mut state) = app.drill_down {
                                    let to_delete = state.checked_paths();
                                    let mut deleted = 0u64;
                                    let mut count = 0usize;
                                    let mut err_count = 0usize;
                                    for (path, size) in &to_delete {
                                        match cleaner::delete_path(path, DeleteMode::Trash) {
                                            Ok(()) => {
                                                deleted = deleted.saturating_add(*size);
                                                count += 1;
                                            }
                                            Err(_) => err_count += 1,
                                        }
                                    }
                                    state.remove_checked();
                                    app.status_message =
                                        Some(trash_status(count, deleted, err_count));
                                }
                                app.mode = AppMode::DrillDown;
                            }
                            KeyCode::Char('n') | KeyCode::Esc => {
                                app.mode = AppMode::DrillDown;
                            }
                            _ => {}
                        },
                        AppMode::Confirm => match key.code {
                            KeyCode::Char('y') | KeyCode::Enter => {
                                let to_delete = app.checked_findings();
                                let count = to_delete.len();
                                match cleaner::clean(&to_delete, DeleteMode::Trash) {
                                    Ok(result) => {
                                        // Failed findings stay visible for inspection.
                                        for item in &mut app.findings {
                                            if item.checked
                                                && result.errors.iter().any(|(path, _)| {
                                                    item.finding.path.to_string_lossy()
                                                        == path.as_str()
                                                })
                                            {
                                                item.checked = false;
                                            }
                                        }
                                        app.remove_checked();
                                        app.status_message = Some(trash_status(
                                            result.moved_count,
                                            result.moved_bytes,
                                            result.errors.len(),
                                        ));
                                    }
                                    Err(e) => {
                                        app.status_message =
                                            Some(format!(" Error cleaning {count} items: {e}"));
                                    }
                                }
                                app.mode = AppMode::Browse;
                                if app.findings.is_empty() {
                                    app.should_quit = true;
                                }
                            }
                            KeyCode::Char('n') | KeyCode::Esc => {
                                app.mode = AppMode::Browse;
                            }
                            _ => {}
                        },
                    }
                }
                _ => {}
            }
        }
    }

    tui::restore()?;
    std::mem::forget(restore);
    if app.findings.is_empty() {
        if let Some(message) = app.status_message {
            println!("{message}");
        }
    }
    Ok(())
}

fn trash_status(count: usize, bytes: u64, failures: usize) -> String {
    let mut message = format!(
        " Moved {count} items to Trash (estimated {})",
        format_bytes(bytes)
    );
    if failures > 0 {
        message.push_str(&format!(", {failures} failed"));
    }
    message
}

#[cfg(test)]
mod tests {
    #[test]
    fn a06_trash_status_reports_moves_and_errors() {
        let status = super::trash_status(1, 12, 2);
        assert!(status.contains("Trash (estimated 12 B)"));
        assert!(status.contains("2 failed"));
        assert!(!status.contains("freed"));
    }
}
