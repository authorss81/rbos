# Redblue Sovereign OS (bos)

The sovereign operating system kernel and desktop workspace for the **Redblue** programming language.

## Architecture Pipeline
Delivered via a strict 6-layer bottom-up dependency pipeline:
1. **Layer 1**: Bare-metal multiboot stub, GDT, IDT & serial console.
2. **Layer 2**: Physical frame allocator, 4KB virtual paging & per-fiber bump arenas.
3. **Layer 3**: Preemptive fiber scheduler, Task Control Blocks (TCB) & timer interrupts.
4. **Layer 4**: VirtIO hardware drivers (Block disk, Net Ethernet, Input keyboard/mouse, GPU display).
5. **Layer 5**: Virtual File System (VFS), RAMFS, TarFS & SimpleFS.
6. **Layer 6**: Userland shell (init, sh) & framebuffer desktop window manager.

## Verification
Fully verified in headless CI via qemu-system-x86_64 -kernel ... -serial stdio -display none with automated serial console assertions.
