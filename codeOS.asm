org 0x7C00            ; загрузка загрузочного сектора по адресу 0х7с00

; ============== ЗАГРУЗОЧНЫЙ СЕКТОР ==============
start:
     cli                  ; запрещаем прерывания
     xor ax, ax
     mov ds, ax
     mov es, ax
     mov ss, ax
     mov sp, 0x7C00        ; sp указывает на текущую вершину стека
     sti
     mov [boot_drive], dl   ; <-- DS здесь еще не обнулен!
     mov si, message

     ; очищаем экран
     mov ah, 00h
     mov al, 02h
     int 10h


; Вывод заголовка на экран
loop1:
     lodsb                ; загрузка очередного символа в al
     cmp al, 0            ; проверка (нулевой символ - конец строки)
     jz loop_exit         ; если все символы вывелись - прыжок (ZF=0)

     cmp al, 13
     je control

     cmp al, 10
     je control

     ; --- Цветной режим ---
     mov ah, 0x09         ; функция печати с цветом
     mov bh, 0x00         ; пишем в видеопамять
     mov bl, 0x0A         ; Зелёный(A) на чёрном фоне (0)
     mov cx, 1            ; кол-во повторений символа
     int 0x10

     ; --- Сдвиг курсора вправо ---
     mov ah, 0x03         ; текущая позиция курсора
     int 0x10
     inc dl
     mov ah, 0x02         ; новая позиция курсора
     int 0x10
     jmp loop1

     int 0x10             ; иначе - вывод на экран
     jmp loop1            ; повторяем с очередным символом

; Последовательно выводим каждый символ логотипа
control:
     mov ah, 0x0E         ; телетайп для корректного перевода строки
     int 0x10
     jmp loop1


loop_exit:
     call getCursorPos      ; получаем позицию курсора

     ; отступаем 2 строчки вниз и ставим курсор слева
     add dh, 2
     xor dl, dl

     ; сообщение о нажатии Enter
     call setCursorPos
     mov bp, continue
     mov cx, continue_len
     call print

     ; переходим в низ экрана
     mov dh, 17h
     mov dl, 01h

     ; рисуем вспомогательное меню
     call setCursorPos
     mov bp, off
     mov cx, off_len
     call print

     ; далее - обработка нажатий клавиш
     jmp wait_key

wait_key:
     call char_in
     cmp al, 'o'
     jz turn_off
     cmp al, 'r'
     jz restart
     cmp al, 0Dh    ; нажатие ENTER -> переходим к загрузке ядра
     jz load_kernel
     jmp wait_key


; ====================== ПОДПРОГРАММЫ ======================
print:
     mov bl, 04h
     mov ah, 13h
     mov al, 1h
     int 10h
     ret

getCursorPos:            ; текущее значение курсора ф-ция 3h, прерывание 10h
     mov ah, 3h          ; в bh страница
     xor bh, bh
     int 10h
     ret

setCursorPos:
     mov ah, 2h          ; установка курсора ф-ция 02h прерывание 10h
     xor bh, bh
     int 10h
     ret

; ожидание нажатой клавиши. Функция 10h, прерывание 16h
char_in:
     mov ah, 10h
     int 16h
     ret

turn_off:
        mov ax,5301h 
        sub bx,bx 
        int 15h 
        jb stop 
        mov ax,530eh 
        sub bx,bx 
        int 15h 
        jb stop 
        mov ax,5307h 
        mov bx,0001h 
        mov cx,0003h 
        int 15h
   stop:
        jmp wait_key
  restart:
        jmp 0xFFFF:0x0000


load_kernel:
     mov ah, 02h
     mov al, 1h
     mov ch, 0
     mov cl, 2
     mov dh, 0
     mov dl, [boot_drive]
     mov bx, 0x7E00
     int 13h

     jmp kernel



; ====================== DATA ======================
message:
     db " ____        _     _        ___  ____  ", 13, 10
     db "| __ )  __ _| | __| | __ _ / _ \/ ___| ", 13, 10
     db "|  _ \ / _` | |/ _` |/ _` | | | \___ \ ", 13, 10
     db "| |_) | (_| | | (_| | (_| | |_| |___) |", 13, 10
     db "|____/ \__,_|_|\__,_|\__,_| \___/|____/ ", 0                                                           
     continue  db   "Press ENTER to continue....", 0
     continue_len = $ - continue
     off       db   "r --restart             o --turn off", 0
     off_len = $ - off       
     boot_drive db 0
     user_name  rb 16              ; зарезервировали 16 байт(символов) под имя пользователя                                                                                                               
ex:
     times 510 - ($ - $$) db 0     ; добавление в машинный код нулей до адреса 510
     dw 0xAA55                     ; запись magic number  (wow o_o)



; ============== ВТОРОЙ СЕКТОР (KERNEL) ==============


; Физически весь этот код находится по адресу 0x7E00
kernel:
     mov ah, 0h
     mov al, 2h
     int 10h
     jmp $

read_line:
     xor cx, cx     ; обнуляем регистр cx

; DI - адрес буфера
; bx - длина
.next_char:
     mov ah, 0h     ; функция BIOS нажатия клавиши
     int 16h        ; прерывание - результат(символ) попадает в al

     cmp al, 13     ; ENTER (0x0D)
     je .done

     cmp al, 8      ; BACKSPACE
     je .backspace

     cmp cx, bx     ; достигли лимита?
     jae .next_char ; игнорирование backspace \ enter - возможно уберу это

     ; ----------- Сохранение символа в память и вывод на экран -----------
     stosb          ; записывает AL по адресу [ES:DI]
     inc cx         ; увеличили счётчик символов

     mov ah, 0Eh    ; вывод очередного символа на экран
     int 10h
     je .next_char

     

