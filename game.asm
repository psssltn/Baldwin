start_blackjack:
    mov ax, 0x0003
    int 0x10
    
    mov si, welcome
    call bj_print
    call nl
    
    mov si, rules
    call bj_print
    call nl
    call nl
    
    mov ah, 0x00
    int 0x1A
    mov [seed], dx      ; dx меняется 18.2 раза в сек.
    mov word [wins], 0
    mov word [losses], 0

game:
    mov byte [plyr], 0
    mov byte [dlr], 0
    mov byte [pcards], 0
    mov byte [dcards], 0
    
    call nl
    mov si, newgame
    call bj_print
    call nl
    
    call card
    mov [plyr], al
    mov [pcards], 1
    call card
    add [plyr], al
    inc byte [pcards]
    call card
    mov [dlr], al
    mov [dcards], 1
    call card
    add [dlr], al
    inc byte [dcards]
    
    call showcards
    
    cmp byte [plyr], 21
    je pbj

pturn:
    mov si, bj_prompt
    call bj_print

.wait_hs:
    xor ax, ax
    int 0x16
    or al, 0x20
    
    cmp al, 'h'
    je phit
    cmp al, 's'
    je pstand
    jmp .wait_hs

phit:
    call card
    add [plyr], al
    inc byte [pcards]
    call showcards
    
    cmp byte [plyr], 21
    je pbj
    cmp byte [plyr], 22
    jge pbust
    jmp pturn

pstand:
    call nl
    mov si, dturn
    call bj_print
    call nl

dloop:
    cmp byte [dlr], 17
    jge check
    
    call card
    add [dlr], al
    inc byte [dcards]
    call showcards
    jmp dloop

check:
    call nl
    cmp byte [dlr], 22
    jge dbust
    
    mov al, [plyr]
    cmp al, [dlr]
    jg pwin
    jl dwin
    je tie

pbj:
    call nl
    mov si, bjmsg
    call bj_print
    call print_player_name
    mov si, winmsg
    call bj_print
    inc word [wins]
    jmp again

pbust:
    call nl
    mov si, bustmsg
    call bj_print
    call print_player_name
    mov si, losesmsg
    call bj_print
    inc word [losses]
    jmp again

dbust:
    call nl
    mov si, dbmsg
    call bj_print
    inc word [wins]
    jmp again

pwin:
    call nl
    call print_player_name
    mov si, winmsg
    call bj_print
    inc word [wins]
    jmp again

dwin:
    call nl
    mov si, losemsg
    call bj_print
    inc word [losses]
    jmp again

tie:
    call nl
    mov si, tiemsg
    call bj_print

again:
    call nl
    mov si, scoremsg
    call bj_print
    mov ax, [wins]
    call pnum
    mov si, slash
    call bj_print
    mov ax, [losses]
    call pnum
    call nl
    call nl
    
    mov si, againmsg
    call bj_print

.wait_yn:
    xor ax, ax
    int 0x16
    or al, 0x20
    
    cmp al, 'y'
    je game
    cmp al, 'n'
    jne .wait_yn
    
    mov si, byemsg
    call bj_print
    call nl
    call print_player_name
    mov si, byeend
    call bj_print
    ret

; Подпрограмма вывода имени игрока (или Guest, если имя пустое)
print_player_name:
    cmp byte [user_name], 0
    je .is_guest
    mov si, user_name
    call bj_print
    ret
.is_guest:
    mov si, guest_word
    call bj_print
    ret

card:
    mov ax, [seed]
    mov dx, 25173    ; Классический множитель для 16-бит ГСЧ
    mul dx           ; DX:AX = AX * 25173
    add ax, 13849    ; Прибавляем нечетное число (чтобы младшие биты не зациклились!)
    mov [seed], ax

    ; Берем остаток от деления на 10 (числа 0..9), чтобы получить карту 1..10
    xor dx, dx
    mov cx, 10       ; Если карты от 1 до 10
    div cx           ; Остаток от деления (0..9) попадает в DL!
    mov al, dl
    inc al           ; Превращаем 0..9 в 1..10
    ret

showcards:
    call nl
    mov si, pmsg
    call bj_print
    mov al, [plyr]
    call pnum
    mov si, cardsmsg
    call bj_print
    mov al, [pcards]
    call pnum
    mov si, closebracket
    call bj_print
    call nl
    
    mov si, dmsg
    call bj_print
    mov al, [dlr]
    call pnum
    mov si, cardsmsg
    call bj_print
    mov al, [dcards]
    call pnum
    mov si, closebracket
    call bj_print
    call nl
    ret

bj_print:
    lodsb
    test al, al
    jz pd2
    mov ah, 0x0E
    int 0x10
    jmp bj_print
pd2:
    ret

input:
    xor cx, cx
inp:
    xor ax, ax
    int 0x16
    cmp al, 13
    je inpdone
    cmp al, 8
    je bj_backspace
    cmp cx, 20
    jge inp
    mov ah, 0x0E
    int 0x10
    stosb
    inc cx
    jmp inp
bj_backspace:
    cmp cx, 0
    je inp
    dec di
    dec cx
    mov al, 8
    mov ah, 0x0E
    int 0x10
    mov al, ' '
    int 0x10
    mov al, 8
    int 0x10
    jmp inp
inpdone:
    mov al, 0
    stosb
    ret

pnum:
    xor ah, ah
    mov bl, 10
    div bl
    mov cl, ah
    cmp al, 0
    je sk10
    add al, '0'
    mov ah, 0x0E
    int 0x10
sk10:
    mov al, cl
    add al, '0'
    mov ah, 0x0E
    int 0x10
    ret

nl:
    mov al, 13
    mov ah, 0x0E
    int 0x10
    mov al, 10
    int 0x10
    ret

welcome  db '*** BLACKJACK 21 ***',0
nameq    db 'Your name: ',0
rules    db 'Goal: get 21 or close without going over.', 13, 10
         db 'Cards 2-10 = face value, J/Q/K = 10, A = 1 or 11',0
newgame  db '--- New Game ---',0
bj_prompt   db '[H]it or [S]tand? ',0
pmsg     db 'You: ',0
dmsg     db 'Dealer: ',0
cardsmsg db ' (',0
closebracket db ')',0
dturn    db 'Dealer draws...',0
bjmsg    db 'BLACKJACK! ',0
bustmsg  db 'Bust! ',0
losesmsg  db ' loses.', 0
dbmsg    db 'Dealer busts! You win!',0
winmsg   db ' wins!', 0
losemsg  db 'Dealer wins.',0
tiemsg   db 'Tie game!',0
scoremsg db 'Score: ',0
slash    db '/',0
againmsg db 'Play again? [Y/N]: ',0
byemsg   db 'Thanks for playing, ',0
byeend   db '! Goodbye!',0
guest_word  db  'Guest', 0

seed         dw 0
pname        rb 21
plyr         db 0
dlr          db 0
pcards       db 0
dcards       db 0
wins         dw 0
losses       dw 0
