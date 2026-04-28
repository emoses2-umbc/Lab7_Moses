# Scroll "SHE" back and forth on 8-digit 7-segment display
# Port B = segment data (0x701), Port A = digit select (0x700)
#
# S = 0x5B, H = 0x76, E = 0x79, blank = 0x00

.equ PORT_A,   0x700
.equ PORT_B,   0x701
.equ PORT_CMD, 0x703

.section .text
.global main

main:
    movb $0x80, %al
    movw $PORT_CMD, %dx
    outb %al, %dx           # program 82C55, ports A and B as outputs

    movb $0, %bl            # bl = scroll position
    movb $0, %bh            # bh = direction, 0 = right, 1 = left

scroll_loop:
    movw $50, %cx
refresh_loop:
    call disp               # refresh all 8 digits
    loop refresh_loop

    testb %bh, %bh
    jnz move_left

move_right:
    incb %bl
    cmpb $5, %bl            # 5 is the last valid start position
    jle scroll_loop
    movb $1, %bh            # hit right edge, flip direction
    jmp scroll_loop

move_left:
    decb %bl
    cmpb $0, %bl
    jge scroll_loop
    movb $0, %bh            # hit left edge, flip direction
    jmp scroll_loop

# scans all 8 digits and sends the correct segment byte for each one
disp:
    push %ax
    push %cx
    push %dx
    push %si

    movw $8, %cx            # loop over 8 digits
    movb $0x7F, %ah         # digit select pattern, bit 0 low = digit 0 active
    movb $0, %dh            # dh = current digit index

digit_loop:
    movb %dh, %al
    subb %bl, %al           # offset from scroll position

    movw $0x00, %si         # default blank

    cmpb $0, %al
    jne check_H
    movw $0x5B, %si         # offset 0 = S
    jmp send_digit

check_H:
    cmpb $1, %al
    jne check_E
    movw $0x76, %si         # offset 1 = H
    jmp send_digit

check_E:
    cmpb $2, %al
    jne send_digit
    movw $0x79, %si         # offset 2 = E

send_digit:
    movb $0x00, %al
    movw $PORT_B, %dx
    outb %al, %dx           # blank segments before switching digit

    movb %ah, %al
    movw $PORT_A, %dx
    outb %al, %dx           # write digit select pattern to Port A

    movb %si, %al
    movw $PORT_B, %dx
    outb %al, %dx           # write segment byte to Port B

    call delay              # hold digit

    rorb $1, %ah            # rotate select pattern to next digit
    incb %dh
    loop digit_loop

    pop %si
    pop %dx
    pop %cx
    pop %ax
    ret

delay:
    push %cx
    movw $0xC350, %cx
delay_loop:
    loop delay_loop
    pop %cx
    ret
