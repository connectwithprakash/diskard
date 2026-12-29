use crossterm::execute;
use crossterm::terminal::{
    disable_raw_mode, enable_raw_mode, EnterAlternateScreen, LeaveAlternateScreen,
};
use ratatui::backend::CrosstermBackend;
use ratatui::Terminal;
use std::io;

pub type Tui = Terminal<CrosstermBackend<io::Stdout>>;

/// Initialize the terminal for TUI mode.
pub fn init() -> io::Result<Tui> {
    enable_raw_mode()?;
    (|| {
        execute!(io::stdout(), EnterAlternateScreen)?;
        let backend = CrosstermBackend::new(io::stdout());
        Terminal::new(backend)
    })()
    .inspect_err(|_| {
        let _ = restore();
    })
}

/// Restore the terminal to normal mode.
pub fn restore() -> io::Result<()> {
    let raw = disable_raw_mode();
    raw.and(execute!(
        io::stdout(),
        LeaveAlternateScreen,
        crossterm::cursor::Show
    ))
}
