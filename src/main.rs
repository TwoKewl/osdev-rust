#![no_std]
#![no_main]

pub mod drivers;

use core::panic::PanicInfo;

#[no_mangle]
pub extern "C" fn _start() -> ! {
    // for i in 1..3 {
    //     for j in 1..3 {
    //         crate::println!("{} * {} = {}", i, j, (i * j));
    //     }
    // }

    let i: i32 = -5;

    crate::println!("Hello, World! {}", i);
    loop {}
}

#[panic_handler]
fn panic(_info: &PanicInfo) -> ! {
    loop {}
}