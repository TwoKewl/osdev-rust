
pub const DISPLAY_WIDTH: usize = 80;
pub const DISPLAY_HEIGHT: usize = 25;

#[macro_export]
macro_rules! control_characters {
    (LINE_FEED) => { '\x0A' };
}

pub struct Writer {
    pub x: usize,
    pub y: usize
}

impl core::fmt::Write for Writer {
    fn write_str(&mut self, s: &str) -> core::fmt::Result {
        unsafe {
            let vga_buffer = 0xB8000 as *mut u16;

            for byte in s.bytes() {
                if (match byte as char {
                    control_characters!{ LINE_FEED } => { true },
                    _ => {
                        let offset = self.y * DISPLAY_WIDTH + self.x;
                        *vga_buffer.add(offset) = 0x0F00 + byte as u16;

                        self.x += 1;

                        false
                    }
                }) || self.x == 80 {
                    self.x = 0;

                    if self.y != 24 {
                        self.y += 1;
                    } else {
                        for i in 0..(DISPLAY_WIDTH * (DISPLAY_HEIGHT - 1)) {
                            *vga_buffer.add(i) = *vga_buffer.add(i + DISPLAY_WIDTH);
                        }
                    }
                }
            }
        }

        Ok(())
    }
}

static mut WRITER: Writer = Writer { x: 0, y: 0 };

pub fn write(args: core::fmt::Arguments) {
    unsafe {
        let _ = core::fmt::write(&mut WRITER, args);
    }
}

#[macro_export]
macro_rules! print {
    ($($arg:tt)*) => {
        let args = core::format_args!($($arg)*);
        crate::drivers::vga::text::write(args);
    };
}

#[macro_export]
macro_rules! println {
    () => {
        crate::print!(control_characters!{ LINE_FEED });
    };

    ($fmt:expr $(, $args:tt)*) => {
        crate::print!(concat!($fmt, control_characters!{ LINE_FEED }) $(, $args)*);
    };
}