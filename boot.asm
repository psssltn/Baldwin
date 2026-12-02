org 0x7C00


start:
    cli
    xor ax, ax
    mov ss, ax
    mov sp, 0x7C00
    sti
    
    mov ax, 0x0003
    int 0x10
    
    ; Показываем сообщение о загрузке
    mov si, loadmsg
    call print
    
    ; Загружаем второй этап (секторы 2-10)
    mov ah, 0x02
    mov al, 9          ; 9 секторов
    mov ch, 0          ; цилиндр 0
    mov cl, 2          ; сектор 2
    mov dh, 0          ; головка 0
    mov bx, 0x7E00     ; адрес загрузки
    int 0x13
    
    jc loaderr
    
    jmp 0x0000:0x7E00

loaderr:
    mov si, errmsg
    call print
    jmp $

print:
    lodsb
    test al, al
    jz pd
    mov ah, 0x0E
    int 0x10
    jmp print
pd:
    ret

loadmsg db 'Loading game...',13,10,0
errmsg  db 'Load error!',0

times 510 - ($ - $$) db 0
dw 0xAA55