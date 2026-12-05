# Redblue Sovereign OS (`rbos`)

The sovereign operating system simulator, kernel, and desktop workspace for the **Redblue** programming language.

## Two-Tier Architecture (`FUTURE_ROADMAP_AND_DEFERRED.md` §§5.2, 11.2, 28.2)
- **Tier 1 (OS Simulator & Microkernel Workbench — Pure Redblue)**:
  CPU emulator, simulated MMU/paging/arenas, TCB preemptive scheduler, VirtIO ring devices, VFS/RAMFS/TarFS/DevFS, and interactive `sh` workspace under `sim/`.
- **Tier 2 (Bare-Metal 6-Layer Kernel & Headless QEMU Pipeline)**:
  1. `kernel/boot/`, `kernel/arch/x86_64/`: Multiboot2 entry, GDT, IDT & COM1 serial console.
  2. `kernel/mem/`: Physical frame allocator, 4KB virtual paging & per-fiber bump arenas.
  3. `kernel/sched/`: Preemptive fiber scheduler, TCB & timer interrupts.
  4. `kernel/drivers/`: VirtIO-Block, Net, Input, GPU, ACPI & NVMe drivers.
  5. `fs/`: VFS, RAMFS, TarFS, DevFS & SimpleFS.
  6. `userland/`, `desktop/`: Sovereign `init`, `sh` & framebuffer window manager.

## Tier 2 Layer 1 (`boot-idt`)

`make iso` builds a Multiboot2 x86_64 kernel with GDT, IDT, and a COM1 serial
console. The boot path prints `RBOS_L1_BOOT_OK`; `make test-headless` boots the
ISO in QEMU and asserts the serial markers. Build prerequisites are `gcc`,
`ld`, GRUB tools, `python3`, and `qemu-system-x86_64`; `xorriso` is optional
because `tools/mkiso.py` provides a self-contained El Torito fallback.

## Tier 2 Layer 2 (`mem-paging`)

`kernel/mem/` parses the Multiboot2 hardware memory map, tracks physical 4 KiB
frames in a bitmap, builds 4-level x86_64 page tables, and provides a kernel
bump heap plus per-fiber bump arenas. The boot path prints
`RBOS_L2_MEMMAP_OK`, `RBOS_L2_FRAME_ALLOC_OK`, `RBOS_L2_PAGE_MAP_OK`,
`RBOS_L2_PAGE_UNMAP_OK`, `RBOS_L2_HEAP_OK`, `RBOS_L2_ARENA_REUSE_OK`, and
`RBOS_L2_BOOT_OK`. `make test-mem-headless` asserts these markers in headless
QEMU; the kernel targets baseline x86-64 so it runs on QEMU's default CPU model.

## Tier 2 Layer 3 (`sched-fibers`)

`kernel/sched/` adds a preemptive fiber scheduler with a fixed TCB table,
register-saving context switches, a 100 Hz PIT timer IRQ on vector 32, and
per-worker Chase-Lev work-stealing run queues. The boot path creates three
kernel fibers plus a monitor, demonstrates FIFO steals and LIFO owner pops, and
prints `RBOS_L3_TCB_INIT_OK`, `RBOS_L3_PIT_OK`, `RBOS_L3_CHASE_LEV_OK`,
`RBOS_L3_FIBERS_READY`, `RBOS_L3_PREEMPT_OK`, and `RBOS_L3_BOOT_OK`.
`make test-sched-headless` boots the ISO and asserts that the serial trace
contains interleaved fiber slices, preemptions, and work steals.

## Tier 2 Layer 4 (`virtio-blk-gpu`)

`kernel/drivers/` enumerates the PCI bus, maps VirtIO modern PCI capabilities,
and sets up split virtqueues. The VirtIO-Block driver performs a write/read
round-trip on a scratch sector and reports its capacity and FNV-1a checksum;
the VirtIO-GPU driver creates a 2D resource, attaches a framebuffer, sets
scanout, transfers the framebuffer, and flushes it. The boot path prints
`RBOS_L4_PCI_SCAN_OK`, `RBOS_L4_VIRTIO_BLK_OK`, `RBOS_L4_VIRTIO_GPU_OK`,
`RBOS_L4_VIRTIO_GPU_SCANOUT_OK`, `RBOS_L4_DRIVERS_OK`, and `RBOS_L4_BOOT_OK`.
`make test-virtio-headless` attaches a temporary raw disk and a VirtIO GPU to
headless QEMU and asserts the block read/write and GPU scanout checksums.

## Tier 2 Layer 4b (`virtio-peripherals`)

`kernel/drivers/` adds the System V periphery: the VirtIO-Net driver reads the
device MAC, posts eight receive buffers, and transmits a real Ethernet ARP
frame; the VirtIO-Input driver reads keyboard/mouse HID identity from config
space and queues event buffers; the ACPI driver walks the RSDP/RSDT/XSDT to the
FADT and DSDT `_S5_` package so `kernel_poweroff()` can enter the S5 sleep
state through PM1a/PM1b control registers; and the NVMe driver enables the
controller, identifies the namespace, creates I/O queues, and performs an LBA 0
write/read checksum round-trip. The boot path prints
`RBOS_L4_VIRTIO_NET_OK`, `RBOS_L4_VIRTIO_INPUT_OK`, `RBOS_L4_ACPI_OK`,
`RBOS_L4_NVME_OK`, `RBOS_L4_PERIPHERALS_OK`, and `RBOS_L4_BOOT_OK`.
`make test-peripherals-headless` attaches VirtIO-Net, VirtIO keyboard/mouse and
an NVMe namespace to headless QEMU, asserts those markers, and requires QEMU to
exit cleanly after the ACPI S5 poweroff.

## Tier 2 Layer 4c (`nvme-disk`)

`kernel/drivers/nvme.c` implements the NVMe PCIe block queue driver. It maps the
controller BAR, enables the controller, identifies the controller and active
namespace, reads the LBA format, creates multiple I/O submission/completion
queue pairs, and exposes `nvme_read`, `nvme_write` and `nvme_flush` block APIs.
Data transfers use PRP1/PRP2 and page-list scatter-gather for multi-page
buffers, and the self-test submits several commands before draining completions
to exercise real queue depth. The boot path prints
`RBOS_L4_NVME_DRIVER_OK`, `RBOS_L4_NVME_QUEUES_OK`,
`RBOS_L4_NVME_READWRITE_OK`, `RBOS_L4_NVME_QUEUE_DEPTH_OK`,
`RBOS_L4_NVME_FLUSH_OK`, `RBOS_L4_NVME_OK`, and `RBOS_L4_BOOT_OK`.
`make test-nvme-headless` attaches a dedicated raw NVMe namespace to headless
QEMU and asserts the queue, multi-block read/write, queue-depth, flush and
clean ACPI poweroff markers.

## Tier 2 Layer 5 (`vfs-storage`)

`fs/` adds the kernel VFS mount layer, RAMFS, DevFS, a ustar TarFS initrd
loader, and a read/write SimpleFS persisted over VirtIO-Block. RAMFS backs the
root tree, DevFS exposes `/dev/uart` and `/dev/null`, TarFS mounts the generated
`tools/mkinitrd.py` ustar image at `/initrd`, and SimpleFS formats a superblock,
inode table and block bitmap on the block device before syncing file data. The
boot path prints `RBOS_L5_RAMFS_OK`, `RBOS_L5_DEVFS_OK`,
`RBOS_L5_VFS_MOUNT_OK`, `RBOS_L5_TARFS_LIST_OK`, `RBOS_L5_TARFS_READ_OK`,
`RBOS_L5_TARFS_OK`, `RBOS_L5_SIMPLEFS_*`, and `RBOS_L5_BOOT_OK`.
`make test-vfs-headless` boots headless QEMU twice against the same raw disk,
asserts file create/write/read and TarFS listing on the first boot, then asserts
that the SimpleFS file is read back after reboot.

## Tier 2 Layer 6a (`userland-shell`)

`userland/` adds the sovereign userland runtime, PID 1 `init`, an interactive
`sh`, and coreutils layered over the kernel VFS and COM1 serial console. `init`
mounts DevFS at `/dev` and the TarFS initrd at `/initrd`, registers itself as
PID 1, spawns `sh` as PID 2, and runs `/initrd/etc/rc` through the shell. The
boot script exercises `echo`, `cat`, `ls`, `pwd`, `uname`, `mkdir`, `cp`, `mv`,
`rm`, `touch`, `head`, and `wc` against the VFS, then `sh` becomes interactive
on `/dev/uart` with line editing and `>` redirection. The boot path prints
`RBOS_L6_INIT_OK PID=1`, `RBOS_L6_VFS_OK`, `RBOS_L6_RC_SOURCE=initrd`,
`RBOS_L6_SH_RC_BEGIN`, `RBOS_L6_COREUTILS_OK`, `RBOS_L6_SH_RC_END`,
`RBOS_L6_SHELL_READY`, `SHELL_READY`, and `RBOS_L6_BOOT_OK`.
`make test-userland-headless` boots headless QEMU, asserts the init -> sh ->
coreutils serial script, then pipes interactive commands to the COM1 shell.

## Tier 2 Layer 6b (`desktop-wm`)

`desktop/` adds the framebuffer desktop workspace layered over the Layer 4
VirtIO-GPU scanout. The compositor maintains a clipped 32-bit BGRA surface,
draws a gradient desktop, a task bar, and three overlapping 2D windows
(Terminal Workspace, Compositor, and Input Router), then transfers and flushes
the composed framebuffer back to the VirtIO-GPU resource. The terminal pane is
a real character grid with an 8x8 bitmap font, line wrapping, scrolling,
backspace handling, a command buffer (`help`, `uname`, `windows`, `input`,
`clear`, `about`), and a focused cursor. The VirtIO-Input router supports
multiple keyboard and mouse devices, translates HID relative/absolute motion
into a clamped framebuffer cursor, tracks buttons and shift state, raises the
window under a left click, and routes printable keys into the focused terminal.
The boot path prints `RBOS_L6_DESKTOP_READY`, `RBOS_L6_DESKTOP_INPUT_ROUTE_OK`,
`RBOS_L6_DESKTOP_OK` with the framebuffer checksum, and
`RBOS_L6_DESKTOP_COMPOSITOR_OK`; the compositor then runs as a scheduler fiber
alongside the serial shell. `make run` attaches `virtio-gpu-pci`,
`virtio-keyboard-pci`, and `virtio-mouse-pci`, while
`make test-desktop-headless` boots headless QEMU with the same devices and
asserts the compositor, terminal, and input-routing markers.
