/* GDT load and code-segment reload helper. */

.section .text
.code64
.global gdt_flush
.type gdt_flush, @function
gdt_flush:
    lgdt (%rdi)
    pushq $0x08
    leaq 1f(%rip), %rax
    pushq %rax
    lretq
1:
    movw $0x10, %ax
    movw %ax, %ds
    movw %ax, %es
    movw %ax, %fs
    movw %ax, %gs
    movw %ax, %ss
    ret
.size gdt_flush, .-gdt_flush
