format PE64 console

include 'win64ax.inc'

entry main

section '.data' data readable writeable
    N db 0 ; Declare an 8-bit integer variable and initialize it, used for number of particles
    M db 0
    n_iter1 dq 300
    n_iter2 dq 49 ; How many frames to skip during rendering (rendering 1/50 of the states)
    variable dq 0.0
    neg_one dq -1.0  ; Define -1.0 as a double-precision float. There might be a best way
    half dq 0.5
    filehandle dq 0

    X dd 20
    Y dd 20
    Z dd 20

    timing dq 0.002 ; Declare a single-precision float (seconds)
    mass dq 1.0
    charge dq 1.0
    gravity dq 2.2
    charge_constant dq 1.0
    radius dq 2.0

    ; Calculate the threshold value (N/matrix_size) * 255
    threshold db 252 ; 255-n/matrix_size*255, where n = 100. For some reason it only works as a byte

    matrix_size equ 8000 ; Matrix size (H * W * Z), where H=20, W=20, Z=20 (this is a matrix that holds a byte in each position. A bit should suffice, but we'll see
    particles_coordinates equ 1200 ; should be around 100 particles. 400 for safety. Multiplied by 3 for x, y and z

    Matrix db matrix_size dup(0) ; Declare a matrix of matrix_size 8-bit integer elements, each initialized to 0
    Particles dq particles_coordinates dup (0.0) ;positions
    Forces dq particles_coordinates dup (0.0)
    Velocities dq particles_coordinates dup (0.0)

    ; Format string for printing each element
    fmt db "%d ",0
    fmtf db "%f ",0
    newline db 0x0A, 0    ; Newline character followed by null terminator


section '.txt' code executable readable

; Main function to initialize and fill the matrix with random values
main:
    fninit
    ; Initialize the random seed with the current time
    invoke time, 0
    invoke srand, rax

    mov rcx, matrix_size  ; Set the loop counter to the size of the matrix
    mov rsi, Matrix       ; Set ESI to point to the start of the matrix
    mov rdi, Particles    ; Set EDI to point to the start of the particles matrix

fill_matrix:              ; I used to unroll the loop, but it was getting to long to have a significant performance improvement

    ; Generate random values and compare with threshold
    push rcx              ; Save the loop counter
    invoke rand
    pop rcx               ; Get the number into ecx

    cmp al, [threshold]
    jb below_threshold
    inc byte [rsi]
    inc byte [N]

    ; Divide ecx by X
    mov rax, rcx          ; Move ecx into eax (low part of dividend)
    idiv dword [X]

    ; Convert the quotient to a float and store it
    cvtsi2sd xmm0, rdx    ; Convert the integer in rax to a double-precision float in xmm0
    movsd qword [rdi], xmm0 ; Store the float in [rdi]

    ; Divide the quotient by Y
    xor rdx, rdx          ; Clear edx (high part of dividend)
    idiv dword [Y]
    cvtsi2sd xmm0, rdx
    movsd qword [rdi+8], xmm0

    ; Divide the new quotient by Z
    xor rdx, rdx          ; Clear edx (high part of dividend)
    idiv dword [Z]
    cvtsi2sd xmm0, rdx
    movsd qword [rdi+16], xmm0

    add rdi, 24            ; Move to the next set of coordinates

below_threshold:

    ; Print the next matrix element
    ;push ecx
    ;movzx eax, byte [esi]
    ;cinvoke printf, fmt, eax
    ;pop ecx

    add rsi, 1            ; Move to the next 4 elements in the matrix. I am using a whole byte to store 1 boolean... I should probably find a way to move bit by bit

    loop fill_matrix      ; Jump if not zero
    mov rdi, Particles    ; Set EDI to point to the start of the particles matrix
    movzx rcx, byte [N]   ; Set how many values of P need to be printed (N * properties of each particle)

;read_matrix:
;    push rcx
;
;    ; Print a newline
;    invoke printf, newline
;
;    mov rax, [rdi]
;    invoke printf, fmtf, rax
;
;    mov rax, [rdi+8]
;    invoke printf, fmtf, rax
;
;    mov rax, [rdi+16]
;    invoke printf, fmtf, rax
;
;    add rdi, 24
;    pop rcx
;
;    loop read_matrix

    mov rdx, [n_iter1]
iterations1:
    mov r11, [n_iter2]
iterations2:
    movzx rcx, byte [N]
    mov [M], cl
    dec rcx
    mov rsi, Particles
    mov rdi, Forces
    mov r10, Velocities
;loop for each particle
forces1:
    mov r8, rsi
    mov r9, rdi
    movzx rbx, byte [M]
    dec rbx
;calculate interaction with each subsequent particle
forces2:
    add r8, 24
    add r9, 24

    movsd xmm2, [rsi]
    subsd xmm2, [r8]
    movsd xmm0, xmm2
    mulsd xmm0, xmm0
    movsd xmm1, xmm0

    movsd xmm3, [rsi+8]
    subsd xmm3, [r8+8]
    movsd xmm0, xmm3
    mulsd xmm0, xmm0
    addsd xmm1, xmm0

    movsd xmm4, [rsi+16]
    subsd xmm4, [r8+16]
    movsd xmm0, xmm4
    mulsd xmm0, xmm0
    addsd xmm1, xmm0

    movsd qword [variable], xmm1

    fld qword [variable]
    fsqrt
    fstp qword [variable]
    ;absolute distance (obtained with Pythagoras)

    movsd xmm5, qword [variable]

    movsd xmm0, qword [charge_constant]
    mulsd xmm0, qword [neg_one]
    mulsd xmm0, qword [mass]
    mulsd xmm0, qword [mass]

    movsd xmm1, xmm5
    addsd xmm1, xmm1
    divsd xmm1, qword [radius]
    movsd xmm6, xmm1
    mulsd xmm1, xmm1
    mulsd xmm1, xmm1
    mulsd xmm1, xmm6
    mulsd xmm1, xmm6
    divsd xmm0, xmm1

    movsd xmm1, qword [gravity]
    mulsd xmm1, qword [mass]
    mulsd xmm1, qword [mass]
    movsd xmm6, xmm5
    mulsd xmm6, xmm6
    divsd xmm1, xmm6
    addsd xmm0, xmm1

    movsd xmm1, qword [charge_constant]
    mulsd xmm1, qword [charge]
    mulsd xmm1, qword [charge]
    movsd xmm6, xmm5
    mulsd xmm6, xmm6
    divsd xmm1, xmm6
    addsd xmm0, xmm1

;calculating directional forces. Multiplying force by distance in one axis over total distance
;x
    movsd xmm1, xmm2
    mulsd xmm1, xmm0
    divsd xmm1, xmm5
    movsd xmm2, xmm1
    addsd xmm2, qword [r9]
    movsd qword [r9], xmm2
    mulsd xmm1, qword [neg_one]
    addsd xmm1, qword [rdi]
    movsd qword [rdi], xmm1

;y
    movsd xmm1, xmm3
    mulsd xmm1, xmm0
    divsd xmm1, xmm5
    movsd xmm3, xmm1
    addsd xmm3, qword [r9+8]
    movsd qword [r9+8], xmm3
    mulsd xmm1, qword [neg_one]
    addsd xmm1, qword [rdi+8]
    movsd qword [rdi+8], xmm1
;z
    movsd xmm1, xmm4
    mulsd xmm1, xmm0
    divsd xmm1, xmm5
    movsd xmm4, xmm1
    addsd xmm4, qword [r9+16]
    movsd qword [r9+16], xmm4
    mulsd xmm1, qword [neg_one]
    addsd xmm1, qword [rdi+16]
    movsd qword [rdi+16], xmm1

    dec rbx
    jnz forces2

;calculating new velocities
    movsd xmm2, qword [rdi]
    divsd xmm2, qword [mass]
    mulsd xmm2, qword [timing]
    addsd xmm2, qword [r10]
    movsd qword [r10], xmm2

    movsd xmm3, qword [rdi+8]
    divsd xmm3, qword [mass]
    mulsd xmm3, qword [timing]
    addsd xmm3, qword [r10+8]
    movsd qword [r10+8], xmm3

    movsd xmm4, qword [rdi+16]
    divsd xmm4, qword [mass]
    mulsd xmm4, qword [timing]
    addsd xmm4, qword [r10+16]
    movsd qword [r10+16], xmm4

;calculating new positions
    movsd xmm0, qword [rdi]
    divsd xmm0, qword [mass]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [half]
    mulsd xmm2, qword [timing]
    addsd xmm0, xmm2
    addsd xmm0, qword [rsi]
    movsd qword [rsi], xmm0

    movsd xmm0, qword [rdi+8]
    divsd xmm0, qword [mass]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [half]
    mulsd xmm3, qword [timing]
    addsd xmm0, xmm3
    addsd xmm0, qword [rsi+8]
    movsd qword [rsi+8], xmm0

    movsd xmm0, qword [rdi+16]
    divsd xmm0, qword [mass]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [half]
    mulsd xmm4, qword [timing]
    addsd xmm0, xmm4
    addsd xmm0, qword [rsi+16]
    movsd qword [rsi+16], xmm0

    mov qword [rdi], 0.0
    mov qword [rdi+8], 0.0
    mov qword [rdi+16], 0.0

    add rsi, 24
    add rdi, 24
    add r10, 24

    dec byte [M]
    dec rcx
    jnz forces1

;doing same operations as before for last particle

;calculating new velocities
    movsd xmm2, qword [rdi]
    divsd xmm2, qword [mass]
    mulsd xmm2, qword [timing]
    addsd xmm2, qword [r10]
    movsd qword [r10], xmm2

    movsd xmm3, qword [rdi+8]
    divsd xmm3, qword [mass]
    mulsd xmm3, qword [timing]
    addsd xmm3, qword [r10+8]
    movsd qword [r10+8], xmm3

    movsd xmm4, qword [rdi+16]
    divsd xmm4, qword [mass]
    mulsd xmm4, qword [timing]
    addsd xmm4, qword [r10+16]
    movsd qword [r10+16], xmm4

;calculating new positions
    movsd xmm0, qword [rdi]
    divsd xmm0, qword [mass]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [half]
    mulsd xmm2, qword [timing]
    addsd xmm0, xmm2
    addsd xmm0, qword [rsi]
    movsd qword [rsi], xmm0

    movsd xmm0, qword [rdi+8]
    divsd xmm0, qword [mass]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [half]
    mulsd xmm3, qword [timing]
    addsd xmm0, xmm3
    addsd xmm0, qword [rsi+8]
    movsd qword [rsi+8], xmm0

    movsd xmm0, qword [rdi+16]
    divsd xmm0, qword [mass]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [half]
    mulsd xmm4, qword [timing]
    addsd xmm0, xmm4
    addsd xmm0, qword [rsi+16]
    movsd qword [rsi+16], xmm0

    mov qword [rdi], 0.0
    mov qword [rdi+8], 0.0
    mov qword [rdi+16], 0.0

    dec r11
    jnz iterations2
;doing this 49 times. Then saving the results the 50th time

    movzx rcx, byte [N]
    mov [M], cl
    dec rcx
    mov rsi, Particles
    mov rdi, Forces
    mov r10, Velocities
;loop for each particle
forces3:
    mov r8, rsi
    mov r9, rdi
    movzx rbx, byte [M]
    dec rbx
;calculate interaction with each subsequent particle
forces4:
    add r8, 24
    add r9, 24

    movsd xmm2, [rsi]
    subsd xmm2, [r8]
    movsd xmm0, xmm2
    mulsd xmm0, xmm0
    movsd xmm1, xmm0

    movsd xmm3, [rsi+8]
    subsd xmm3, [r8+8]
    movsd xmm0, xmm3
    mulsd xmm0, xmm0
    addsd xmm1, xmm0

    movsd xmm4, [rsi+16]
    subsd xmm4, [r8+16]
    movsd xmm0, xmm4
    mulsd xmm0, xmm0
    addsd xmm1, xmm0

    movsd qword [variable], xmm1

    fld qword [variable]
    fsqrt
    fstp qword [variable]
    ;absolute distance (obtained with Pythagoras)

    movsd xmm5, qword [variable]

    movsd xmm0, qword [charge_constant]
    mulsd xmm0, qword [neg_one]
    mulsd xmm0, qword [mass]
    mulsd xmm0, qword [mass]

    movsd xmm1, xmm5
    addsd xmm1, xmm1
    divsd xmm1, qword [radius]
    movsd xmm6, xmm1
    mulsd xmm1, xmm1
    mulsd xmm1, xmm1
    mulsd xmm1, xmm6
    mulsd xmm1, xmm6
    divsd xmm0, xmm1

    movsd xmm1, qword [gravity]
    mulsd xmm1, qword [mass]
    mulsd xmm1, qword [mass]
    movsd xmm6, xmm5
    mulsd xmm6, xmm6
    divsd xmm1, xmm6
    addsd xmm0, xmm1

    movsd xmm1, qword [charge_constant]
    mulsd xmm1, qword [charge]
    mulsd xmm1, qword [charge]
    movsd xmm6, xmm5
    mulsd xmm6, xmm6
    divsd xmm1, xmm6
    addsd xmm0, xmm1

;calculating directional forces. Multiplying force by distance in one axis over total distance
;x
    movsd xmm1, xmm2
    mulsd xmm1, xmm0
    divsd xmm1, xmm5
    movsd xmm2, xmm1
    addsd xmm2, qword [r9]
    movsd qword [r9], xmm2
    mulsd xmm1, qword [neg_one]
    addsd xmm1, qword [rdi]
    movsd qword [rdi], xmm1

;y
    movsd xmm1, xmm3
    mulsd xmm1, xmm0
    divsd xmm1, xmm5
    movsd xmm3, xmm1
    addsd xmm3, qword [r9+8]
    movsd qword [r9+8], xmm3
    mulsd xmm1, qword [neg_one]
    addsd xmm1, qword [rdi+8]
    movsd qword [rdi+8], xmm1
;z
    movsd xmm1, xmm4
    mulsd xmm1, xmm0
    divsd xmm1, xmm5
    movsd xmm4, xmm1
    addsd xmm4, qword [r9+16]
    movsd qword [r9+16], xmm4
    mulsd xmm1, qword [neg_one]
    addsd xmm1, qword [rdi+16]
    movsd qword [rdi+16], xmm1

    dec rbx
    jnz forces4

;calculating new velocities
    movsd xmm2, qword [rdi]
    divsd xmm2, qword [mass]
    mulsd xmm2, qword [timing]
    addsd xmm2, qword [r10]
    movsd qword [r10], xmm2

    movsd xmm3, qword [rdi+8]
    divsd xmm3, qword [mass]
    mulsd xmm3, qword [timing]
    addsd xmm3, qword [r10+8]
    movsd qword [r10+8], xmm3

    movsd xmm4, qword [rdi+16]
    divsd xmm4, qword [mass]
    mulsd xmm4, qword [timing]
    addsd xmm4, qword [r10+16]
    movsd qword [r10+16], xmm4

;calculating new positions
    movsd xmm0, qword [rdi]
    divsd xmm0, qword [mass]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [half]
    mulsd xmm2, qword [timing]
    addsd xmm0, xmm2
    addsd xmm0, qword [rsi]
    movsd qword [rsi], xmm0

    movsd xmm0, qword [rdi+8]
    divsd xmm0, qword [mass]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [half]
    mulsd xmm3, qword [timing]
    addsd xmm0, xmm3
    addsd xmm0, qword [rsi+8]
    movsd qword [rsi+8], xmm0

    movsd xmm0, qword [rdi+16]
    divsd xmm0, qword [mass]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [half]
    mulsd xmm4, qword [timing]
    addsd xmm0, xmm4
    addsd xmm0, qword [rsi+16]
    movsd qword [rsi+16], xmm0

;print positions
    push rdi
    push r10
    push rcx
    push rdx
    push rsi
    push r11

    ; Align the stack to 16 bytes
    sub rsp, 8


    ; Open the file for appending
    invoke fopen, 'particles.txt', 'a'
    mov [filehandle], rax
    mov rax, [rsi]
    invoke fprintf, [filehandle], fmtf, rax
    mov rax, [rsi+8]
    invoke fprintf, [filehandle], fmtf, rax
    mov rax, [rsi+16]
    invoke fprintf, [filehandle], fmtf, rax
    ; Write a newline to the file
    invoke fprintf, [filehandle], newline
    ; Close the file
    invoke fclose, [filehandle]

    ; Restore the stack alignment
    add rsp, 8

    pop r11  ; Restore r11
    pop rsi
    pop rdx
    pop rcx
    pop r10
    pop rdi

    mov qword [rdi], 0.0
    mov qword [rdi+8], 0.0
    mov qword [rdi+16], 0.0

    add rsi, 24
    add rdi, 24
    add r10, 24

    dec byte [M]
    dec rcx
    jnz forces3

;doing same operations as before for last particle

;calculating new velocities
    movsd xmm2, qword [rdi]
    divsd xmm2, qword [mass]
    mulsd xmm2, qword [timing]
    addsd xmm2, qword [r10]
    movsd qword [r10], xmm2

    movsd xmm3, qword [rdi+8]
    divsd xmm3, qword [mass]
    mulsd xmm3, qword [timing]
    addsd xmm3, qword [r10+8]
    movsd qword [r10+8], xmm3

    movsd xmm4, qword [rdi+16]
    divsd xmm4, qword [mass]
    mulsd xmm4, qword [timing]
    addsd xmm4, qword [r10+16]
    movsd qword [r10+16], xmm4

;calculating new positions
    movsd xmm0, qword [rdi]
    divsd xmm0, qword [mass]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [half]
    mulsd xmm2, qword [timing]
    addsd xmm0, xmm2
    addsd xmm0, qword [rsi]
    movsd qword [rsi], xmm0

    movsd xmm0, qword [rdi+8]
    divsd xmm0, qword [mass]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [half]
    mulsd xmm3, qword [timing]
    addsd xmm0, xmm3
    addsd xmm0, qword [rsi+8]
    movsd qword [rsi+8], xmm0

    movsd xmm0, qword [rdi+16]
    divsd xmm0, qword [mass]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [timing]
    mulsd xmm0, qword [half]
    mulsd xmm4, qword [timing]
    addsd xmm0, xmm4
    addsd xmm0, qword [rsi+16]
    movsd qword [rsi+16], xmm0

;print positions
    push rdi
    push r10
    push rcx
    push rdx
    push rsi
    push r11

    ; Align the stack to 16 bytes
    sub rsp, 8


    ; Open the file for appending
    invoke fopen, 'particles.txt', 'a'
    mov [filehandle], rax
    mov rax, [rsi]
    invoke fprintf, [filehandle], fmtf, rax
    mov rax, [rsi+8]
    invoke fprintf, [filehandle], fmtf, rax
    mov rax, [rsi+16]
    invoke fprintf, [filehandle], fmtf, rax
    ; Write a newline to the file
    invoke fprintf, [filehandle], newline
    ; Write a newline to the file
    invoke fprintf, [filehandle], newline
    ; Close the file
    invoke fclose, [filehandle]

    ; Restore the stack alignment
    add rsp, 8

    pop r11  ; Restore r11
    pop rsi
    pop rdx
    pop rcx
    pop r10
    pop rdi

    mov qword [rdi], 0.0
    mov qword [rdi+8], 0.0
    mov qword [rdi+16], 0.0

    dec rdx
    jnz iterations1

    invoke printf, newline
    movzx rax, byte[N]
    invoke printf, fmt, rax

;Read forces
;    mov rsi, Forces
;    movzx rcx, byte[N]
;read_forces:
;    push rcx
;    mov rax, [rsi]
;    invoke printf, fmtf, rax
;    pop rcx
;    add rsi, 24
;    loop read_forces

    ; Wait for a key press
    invoke getchar

section '.idata' import data readable

library kernel32,'kernel32.dll',\
        msvcrt,'msvcrt.dll'

import kernel32,\

import msvcrt,\
       fopen, 'fopen',\
       fprintf, 'fprintf',\
       fclose, 'fclose',\
       printf,'printf',\
       rand,'rand',\
       srand,'srand',\
       time,'time',\
       getchar,'getchar'