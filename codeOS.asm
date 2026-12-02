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
     mov si, message

     ; очищаем экран
     mov al, 02h
     mov ah, 00h
     int 10h

     call getCursorPos      ; получаем позицию курсора

     ; вывод строки
     mov bp, offset msg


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

control:
     mov ah, 0x0E         ; телетайп для корректного перевода строки
     int 0x10
     jmp loop1


loop_exit:
     jmp  $              ; постоянно прыгает на адрес текущей строки в памяти (бесконечный цикл)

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

setCursosPos:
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
        ret
  restart:
        jmp 0xFFFF



; ====================== DATA ======================
message:
     db " ____        _     _        ___  ____  ", 13, 10
     db "| __ )  __ _| | __| | __ _ / _ \/ ___| ", 13, 10
     db "|  _ \ / _` | |/ _` |/ _` | | | \___ \ ", 13, 10
     db "| |_) | (_| | | (_| | (_| | |_| |___) |", 13, 10
     db "|____/ \__,_|_|\__,_|\__,_| \___/|____/ ", 0                                                           
     msg  db   "Hello there!", 0                                                                                                                               
ex:
     times 510 - ($ - $$) db 0     ; добавление в машинный код нулей до адреса 510
     dw 0xAA55                     ; запись magic number  (wow o_o)
