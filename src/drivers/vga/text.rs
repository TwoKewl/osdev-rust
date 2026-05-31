
pub const DISPLAY_WIDTH: usize = 80;
pub const DISPLAY_HEIGHT: usize = 25;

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
                    '\x0A' => true,
                    _ => {
                        let offset = self.y * DISPLAY_WIDTH + self.x;
                        core::ptr::write_volatile(vga_buffer.add(offset), 0x0F00 | byte as u16);

                        self.x += 1;

                        false
                    }
                }) || self.x == DISPLAY_WIDTH {
                    self.x = 0;

                    if self.y < DISPLAY_HEIGHT - 1 {
                        self.y += 1;
                    } else {
                        // scroll all rows up by one
                        for i in 0..(DISPLAY_WIDTH * (DISPLAY_HEIGHT - 1)) {
                            let val = core::ptr::read_volatile(vga_buffer.add(i + DISPLAY_WIDTH));
                            core::ptr::write_volatile(vga_buffer.add(i), val);
                        }
                        // clear the last row
                        for i in (DISPLAY_WIDTH * (DISPLAY_HEIGHT - 1))..(DISPLAY_WIDTH * DISPLAY_HEIGHT) {
                            core::ptr::write_volatile(vga_buffer.add(i), 0x0F00);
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
    ($($arg:tt)*) => {{
        let args = core::format_args!($($arg)*);
        crate::drivers::vga::text::write(args);
    }};
}

#[macro_export]
macro_rules! println {
    () => {
        crate::print!("\n");
    };

    ($fmt:literal $(, $($rest:tt)*)?) => {
        crate::print!(concat!($fmt, "\n") $(, $($rest)*)?);
    };
}