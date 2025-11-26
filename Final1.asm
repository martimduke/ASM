includelib ucrt.lib       
includelib kernel32.lib    
includelib msvcrt.lib     

extern getchar:proc
extern ExitProcess:proc
extern GetStdHandle:proc
extern SetConsoleCursorInfo:proc
extern SetConsoleCursorPosition:proc
extern WriteConsoleA:proc
extern SetConsoleTitleA:proc
extern srand:proc
extern rand:proc
extern time:proc
extern Sleep:proc
extern GetAsyncKeyState:proc

; --- Constantes ---
ecra_grande  equ 80
ecra_pequeno equ 25
tamanho_max_cobra equ 200
GAME_SPEED equ 150

; --- Estruturas de dados da API e do Jogo ---
COORD STRUCT
    X WORD ?
    Y WORD ?
COORD ENDS

CONSOLE_CURSOR_INFO STRUCT
    dwSize   DWORD ?
    bVisible DWORD ? 
CONSOLE_CURSOR_INFO ENDS

.data
    consoleTitle db "   Snake Game  ", 0
    gameOverMsg db "G A M E   O V E R !", 0
    pressKeyMsg db "Pressione qualquer tecla para sair...", 0
    
    scoreMsg     db "Pontuacao: ", 0
    scoreBuffer  db 11 dup(0) ; Buffer para guardar a string da pontuação

    ; --- Mensagens da Tela Inicial ---
    titleMsg db "S N A K E   G A M E", 0
    membersTitle db "Membros do Grupo:", 0
    member1 db "-Martim Duque (68353)", 0
    member2 db "-Vasco (68276)", 0
    member3 db "-Goncalo (68041)", 0
    instructionsTitle db "Instrucoes Jogo:", 0
    instr1 db "Mover Direita (seta direita ou L)", 0
    instr2 db "Mover Esquerda (seta esquerda ou J)", 0
    instr3 db "Mover Cima (seta cima ou I)", 0
    instr4 db "Mover Baixo (seta baixo ou K)", 0
    startMsg db "Pressione qualquer tecla para jogar...", 0

    hConsoleOutput dq ?
    charsWritten   dd ?

    ; --- Variáveis de Estado do Jogo (ANTES do buffer) ---
    snakeBody COORD tamanho_max_cobra dup(<0,0>)
    snakeDim  dd 1
    direction dd 3
    foodPos COORD <0,0>
    score    dd 0
    gameOver db 0

    ; --- Buffer de Ecrã (NO FIM) ---
    screenBuffer db ecra_grande * ecra_pequeno dup(' ')

.code

;*****************************************************************
; LimparBuffer
; Descrição: Preenche todo o 'screenBuffer' com o caractere de espaço.
; Input: Nenhum.
; Output: Modifica a variável global 'screenBuffer'.
; Retorna: Nada.
;*****************************************************************
LimparBuffer proc
    push rdi
    push rcx
    push rax  
    lea rdi, screenBuffer
    mov rcx, ecra_grande * ecra_pequeno
    mov al, ' '
    rep stosb
    pop rax   
    pop rcx
    pop rdi
    ret
LimparBuffer endp

;*****************************************************************
; EscreveCaracterNoBuffer
; Descrição: Coloca um único caractere numa posição (X, Y) do 'screenBuffer'.
; Input: RCX = coordenada X, RDX = coordenada Y, R8B = caractere a escrever.
; Output: Modifica a variável global 'screenBuffer'.
; Retorna: Nada.
;*****************************************************************
EscreveCaracterNoBuffer proc
    test rcx, rcx
    js invalid_coords
    cmp rcx, ecra_grande
    jge invalid_coords
    test rdx, rdx
    js invalid_coords
    cmp rdx, ecra_pequeno
    jge invalid_coords
    push rax
    push rbx
    push rdi
    push rcx 
    push rdx
    mov rax, rdx
    mov rbx, ecra_grande
    mul rbx
    add rax, rcx
    lea rdi, screenBuffer
    add rdi, rax
    mov [rdi], r8b
    pop rdx
    pop rcx
    pop rdi
    pop rbx
    pop rax
invalid_coords:
    ret
EscreveCaracterNoBuffer endp

;*****************************************************************
; EcraBuffer
; Descrição: Desenha o conteúdo completo do 'screenBuffer' na janela da consola.
; Input: Lê as variáveis globais 'hConsoleOutput' e 'screenBuffer'.
; Output: Escreve na consola.
; Retorna: Nada.
;*****************************************************************
EcraBuffer proc
    push rax
    push rbx
    push rcx
    push rdx
    push r9
    mov rbx, 0
    shl rbx, 16
    or bx, 0
    mov rdx, rbx
    mov rcx, [hConsoleOutput]
    sub rsp, 28h 
    call SetConsoleCursorPosition
    add rsp, 28h
    mov qword ptr [rsp+48h], 0
    mov rcx, [hConsoleOutput]
    lea rdx, screenBuffer
    mov r8d, ecra_grande * ecra_pequeno
    lea r9, charsWritten
    sub rsp, 28h
    call WriteConsoleA
    add rsp, 28h
    pop r9
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret
EcraBuffer endp

;*****************************************************************
; InitConsole
; Descrição: Configura a janela da consola, definindo o título e ocultando o cursor.
; Input: Nenhum.
; Output: Modifica a variável global 'hConsoleOutput'.
; Retorna: Nada.
;*****************************************************************
InitConsole proc
    mov rcx, -11 
    sub rsp, 28h 
    call GetStdHandle
    add rsp, 28h
    mov [hConsoleOutput], rax
    mov dword ptr [rsp+20h], 100
    mov dword ptr [rsp+24h], 0
    mov rcx, [hConsoleOutput]
    lea rdx, [rsp+20h]
    sub rsp, 28h
    call SetConsoleCursorInfo
    add rsp, 28h
    lea rcx, consoleTitle
    sub rsp, 28h
    call SetConsoleTitleA
    add rsp, 28h
    ret
InitConsole endp

;*****************************************************************
; DesenhaBordas
; Descrição: Desenha as bordas do campo de jogo no 'screenBuffer'.
; Input: Nenhum.
; Output: Modifica 'screenBuffer' através da função 'EscreveCaracterNoBuffer'.
; Retorna: Nada.
;*****************************************************************
DesenhaBordas proc
    mov rcx, 0
draw_horizontal_loop:
    cmp rcx, ecra_grande
    je end_horizontal_loop
    mov rdx, 0
    mov r8b, 23h
    call EscreveCaracterNoBuffer
    mov rdx, ecra_pequeno - 1
    mov r8b, 23h
    call EscreveCaracterNoBuffer
    inc rcx
    jmp draw_horizontal_loop
end_horizontal_loop:
    mov rdx, 1
draw_vertical_loop:
    cmp rdx, ecra_pequeno - 1
    je end_vertical_loop
    mov rcx, 0
    mov r8b, 23h
    call EscreveCaracterNoBuffer
    mov rcx, ecra_grande - 1
    mov r8b, 23h
    call EscreveCaracterNoBuffer
    inc rdx
    jmp draw_vertical_loop
end_vertical_loop:
    ret
DesenhaBordas endp

;*****************************************************************
; InitGame
; Descrição: Inicializa as variáveis de estado para uma nova partida.
; Input: Nenhum.
; Output: Modifica 'snakeBody', 'snakeDim', 'direction', 'score', 'gameOver' e a semente do gerador aleatório.
; Retorna: Nada.
;*****************************************************************
InitGame proc
    sub rsp, 28h 
    xor rcx, rcx
    call time    
    add rsp, 28h 
    sub rsp, 28h
    mov rcx, rax
    call srand
    add rsp, 28h 
    mov snakeBody[0].X, 40
    mov snakeBody[0].Y, 12
    mov dword ptr [snakeDim], 1
    mov dword ptr [direction], 3
    mov dword ptr [score], 0
    mov byte ptr [gameOver], 0
    ret
InitGame endp

;*****************************************************************
; DesenhaCobra
; Descrição: Desenha a cobra no 'screenBuffer' ('@' para cabeça, '+' para corpo).
; Input: Lê as variáveis globais 'snakeBody' e 'snakeDim'.
; Output: Modifica 'screenBuffer' através da função 'EscreveCaracterNoBuffer'.
; Retorna: Nada.
;*****************************************************************
DesenhaCobra proc
    push rsi
    push rcx
    push rdx
    push r8
    push r10
    xor r10, r10
draw_snake_loop:
    mov ecx, [snakeDim]
    cmp r10, rcx
    jge end_draw_snake_loop
    lea rsi, snakeBody
    mov rax, r10
    imul rax, sizeof COORD
    add rsi, rax
    mov cx, (COORD ptr [rsi]).X
    mov dx, (COORD ptr [rsi]).Y
    cmp r10, 0
    jne is_body
    mov r8b, '@'
    jmp draw_segment
is_body:
    mov r8b, '+'
draw_segment:
    call EscreveCaracterNoBuffer
    inc r10
    jmp draw_snake_loop
end_draw_snake_loop:
    pop r10
    pop r8
    pop rdx
    pop rcx
    pop rsi
    ret
DesenhaCobra endp

;*****************************************************************
; EstaPosicaoNaCobra
; Descrição: Verifica se uma coordenada (X, Y) está ocupada pela cobra.
; Input: CX = coordenada X, DX = coordenada Y.
; Output: RAX = resultado da verificação.
; Retorna: 1 se a posição está ocupada, 0 caso contrário.
;*****************************************************************
EstaPosicaoNaCobra proc
    push rsi
    push rdi
    push rcx
    push rdx
    push r10
    xor r10, r10
check_snake_loop:
    mov edi, [snakeDim]
    cmp r10d, edi
    jge not_on_snake
    lea rsi, snakeBody
    mov rax, r10
    imul rax, sizeof COORD
    add rsi, rax
    mov ax, (COORD ptr [rsi]).X
    cmp cx, ax
    jne next_segment
    mov ax, (COORD ptr [rsi]).Y
    cmp dx, ax
    jne next_segment
    mov rax, 1
    jmp end_check_snake
next_segment:
    inc r10
    jmp check_snake_loop
not_on_snake:
    mov rax, 0
end_check_snake:
    pop r10
    pop rdx
    pop rcx
    pop rdi
    pop rsi
    ret
EstaPosicaoNaCobra endp

;*****************************************************************
; GerarComida
; Descrição: Gera uma nova posição para a comida, garantindo que não colide com a cobra ou as paredes.
; Input: Nenhum.
; Output: Modifica a variável global 'foodPos'.
; Retorna: Nada.
;*****************************************************************
GerarComida proc
    sub rsp, 28h
generate_loop:
    call rand
    xor rdx, rdx
    mov rbx, ecra_grande - 2
    div rbx
    mov rcx, rdx
    inc rcx
    call rand
    xor rdx, rdx
    mov rbx, ecra_pequeno - 2
    div rbx
    inc rdx
    cmp rcx, 1
    jl generate_loop
    cmp rcx, ecra_grande - 1
    jge generate_loop
    cmp rdx, 1
    jl generate_loop
    cmp rdx, ecra_pequeno - 1
    jge generate_loop
    call EstaPosicaoNaCobra
    cmp rax, 1
    je generate_loop
    mov foodPos.X, cx
    mov foodPos.Y, dx
    add rsp, 28h
    ret
GerarComida endp

;*****************************************************************
; DesenhaComida
; Descrição: Desenha o caractere da comida ('*') no 'screenBuffer'.
; Input: Lê a variável global 'foodPos'.
; Output: Modifica 'screenBuffer' através da função 'EscreveCaracterNoBuffer'.
; Retorna: Nada.
;*****************************************************************
DesenhaComida proc
    push rcx
    push rdx
    push r8
    mov cx, foodPos.X
    mov dx, foodPos.Y
    mov r8b, '*'
    call EscreveCaracterNoBuffer
    pop r8
    pop rdx
    pop rcx
    ret
DesenhaComida endp

;*****************************************************************
; MoveCobra
; Descrição: Move a cobra, deteta colisões e atualiza o estado do jogo.
; Input: Lê 'direction', 'snakeBody', 'snakeDim', 'foodPos'.
; Output: Modifica 'snakeBody', 'snakeDim', 'gameOver'.
; Retorna: Nada.
;*****************************************************************
MoveCobra proc
    local newHeadPos:COORD
    mov ax, snakeBody[0].X
    mov newHeadPos.X, ax
    mov ax, snakeBody[0].Y
    mov newHeadPos.Y, ax
    mov eax, [direction]
    cmp eax, 0
    je move_up
    cmp eax, 1
    je move_down
    cmp eax, 2
    je move_left
    cmp eax, 3
    je move_right
    jmp end_move
move_up:
    dec newHeadPos.Y
    jmp check_collisions
move_down:
    inc newHeadPos.Y
    jmp check_collisions
move_left:
    dec newHeadPos.X
    jmp check_collisions
move_right:
    inc newHeadPos.X
check_collisions:
    mov ax, newHeadPos.X
    cmp ax, 0
    je set_game_over
    cmp ax, ecra_grande - 1
    je set_game_over
    mov ax, newHeadPos.Y
    cmp ax, 0
    je set_game_over
    cmp ax, ecra_pequeno - 1
    je set_game_over
    mov ax, newHeadPos.X
    cmp ax, foodPos.X
    jne no_food_collision
    mov ax, newHeadPos.Y
    cmp ax, foodPos.Y
    jne no_food_collision
    inc dword ptr [snakeDim]
    sub rsp, 28h
    call GerarComida
    add rsp, 28h
    jmp update_head
no_food_collision:
    mov ecx, [snakeDim]
    dec ecx
move_body_loop:
    cmp ecx, 0
    jle update_head
    lea rsi, snakeBody
    mov rax, rcx
    dec rax
    imul rax, sizeof COORD
    add rsi, rax
    lea rdi, snakeBody
    mov rax, rcx
    imul rax, sizeof COORD
    add rdi, rax
    mov eax, dword ptr [rsi]
    mov dword ptr [rdi], eax
    dec ecx
    jmp move_body_loop
update_head:
    mov ax, newHeadPos.X
    mov snakeBody[0].X, ax
    mov ax, newHeadPos.Y
    mov snakeBody[0].Y, ax
    jmp end_move
set_game_over:
    mov byte ptr [gameOver], 1
end_move:
    ret
MoveCobra endp

;*****************************************************************
; ConverterNumParaString 
; Descrição: Converte um número inteiro para uma string de texto.
; Input: RAX = número a converter, RDI = ponteiro para o buffer de destino.
; Output: Escreve a string no buffer apontado por RDI.
; Retorna: Nada.
;*****************************************************************
ConverterNumParaString proc
    push rbx
    push rcx
    push rdx
    mov rbx, 10
    xor rcx, rcx
convert_loop:
    xor rdx, rdx
    div rbx
    add rdx, '0'
    push rdx
    inc rcx
    test rax, rax
    jnz convert_loop
write_loop:
    pop rax
    mov [rdi], al
    inc rdi
    loop write_loop
    mov byte ptr [rdi], 0
    pop rdx
    pop rcx
    pop rbx
    ret
ConverterNumParaString endp

;*****************************************************************
; EcraGameOver
; Descrição: Mostra a tela de fim de jogo com a pontuação final.
; Input: Lê 'gameOverMsg', 'pressKeyMsg', 'snakeDim'.
; Output: Modifica 'screenBuffer' e exibe no ecrã.
; Retorna: Nada.
;*****************************************************************
EcraGameOver proc
    ; Calcular pontuação final: (snakeDim - 1) + snakeDim
    mov eax, [snakeDim]
    mov ebx, eax
    dec ebx
    add eax, ebx
    mov dword ptr [score], eax

    ; Desenhar "G A M E   O V E R !"
    mov rdx, 10
    mov rcx, 32
    lea rsi, gameOverMsg
write_game_over_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_game_over_msg
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_game_over_loop
done_game_over_msg:

    ; Desenhar "Pontuacao: "
    mov rdx, 12
    mov rcx, 32
    lea rsi, scoreMsg
write_score_msg_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_score_msg
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_score_msg_loop
done_score_msg:

    ; Converter e desenhar o valor da pontuação
    mov eax, [score]
    lea rdi, scoreBuffer
    call ConverterNumParaString
    lea rsi, scoreBuffer
write_score_val_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_score_val
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_score_val_loop
done_score_val:

    ; Desenhar "Pressione qualquer tecla para sair..."
    mov rdx, 14
    mov rcx, 25
    lea rsi, pressKeyMsg
write_press_key_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_press_key_msg
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_press_key_loop
done_press_key_msg:

    call EcraBuffer
    ret
EcraGameOver endp

;*****************************************************************
; EcraGameStart
; Descrição: Exibe a tela inicial com título, membros e instruções.
; Input: Nenhum.
; Output: Modifica 'screenBuffer' e exibe no ecrã.
; Retorna: Nada.
;*****************************************************************
EcraGameStart proc
    call LimparBuffer
    mov rdx, 5
    mov rcx, 30
    lea rsi, titleMsg
write_title_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_title
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_title_loop
done_title:
    mov rdx, 12
    mov rcx, 5
    lea rsi, membersTitle
write_members_title_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_members_title
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_members_title_loop
done_members_title:
    mov rdx, 14
    mov rcx, 5
    lea rsi, member1
write_member1_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_member1
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_member1_loop
done_member1:
    mov rdx, 15
    mov rcx, 5
    lea rsi, member2
write_member2_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_member2
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_member2_loop
done_member2:
    mov rdx, 16
    mov rcx, 5
    lea rsi, member3
write_member3_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_member3
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_member3_loop
done_member3:
    mov rdx, 12
    mov rcx, 45
    lea rsi, instructionsTitle
write_instr_title_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_instr_title
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_instr_title_loop
done_instr_title:
    mov rdx, 14
    mov rcx, 45
    lea rsi, instr1
write_instr1_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_instr1
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_instr1_loop
done_instr1:
    mov rdx, 15
    mov rcx, 45
    lea rsi, instr2
write_instr2_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_instr2
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_instr2_loop
done_instr2:
    mov rdx, 16
    mov rcx, 45
    lea rsi, instr3
write_instr3_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_instr3
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_instr3_loop
done_instr3:
    mov rdx, 17
    mov rcx, 45
    lea rsi, instr4
write_instr4_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_instr4
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_instr4_loop
done_instr4:
    mov rdx, 21
    mov rcx, 20
    lea rsi, startMsg
write_start_msg_loop:
    mov r8b, [rsi]
    cmp r8b, 0
    je done_start_msg
    call EscreveCaracterNoBuffer
    inc rcx
    inc rsi
    jmp write_start_msg_loop
done_start_msg:
    call EcraBuffer
    ret
EcraGameStart endp

;*****************************************************************
; EstadoDasTeclas
; Descrição: Verifica o estado das teclas de movimento e atualiza a direção da cobra.
; Input: Lê a variável global 'direction'.
; Output: Modifica a variável global 'direction'.
; Retorna: Nada.
;*****************************************************************
EstadoDasTeclas proc
    sub rsp, 28h
    mov ecx, [direction]
    cmp ecx, 1
    je check_down_key
    mov ecx, 26h
    call GetAsyncKeyState
    test ax, 8000h
    jnz set_direction_up
    mov ecx, 'I'
    call GetAsyncKeyState
    test ax, 8000h
    jnz set_direction_up
    jmp check_down_key
set_direction_up:
    mov dword ptr [direction], 0
    jmp end_input_processing
check_down_key:
    mov ecx, [direction]
    cmp ecx, 0
    je check_left_key
    mov ecx, 28h
    call GetAsyncKeyState
    test ax, 8000h
    jnz set_direction_down
    mov ecx, 'K'
    call GetAsyncKeyState
    test ax, 8000h
    jnz set_direction_down
    jmp check_left_key
set_direction_down:
    mov dword ptr [direction], 1
    jmp end_input_processing
check_left_key:
    mov ecx, [direction]
    cmp ecx, 3
    je check_right_key
    mov ecx, 25h
    call GetAsyncKeyState
    test ax, 8000h
    jnz set_direction_left
    mov ecx, 'J'
    call GetAsyncKeyState
    test ax, 8000h
    jnz set_direction_left
    jmp check_right_key
set_direction_left:
    mov dword ptr [direction], 2
    jmp end_input_processing
check_right_key:
    mov ecx, [direction]
    cmp ecx, 2
    je end_input_processing
    mov ecx, 27h
    call GetAsyncKeyState
    test ax, 8000h
    jnz set_direction_right
    mov ecx, 'L'
    call GetAsyncKeyState
    test ax, 8000h
    jnz set_direction_right
    jmp end_input_processing
set_direction_right:
    mov dword ptr [direction], 3
end_input_processing:
    add rsp, 28h
    ret
EstadoDasTeclas endp


main proc
    sub rsp, 28h
    call InitConsole
    call EcraGameStart
    call getchar
    call InitGame
    call GerarComida
game_loop:
    call EstadoDasTeclas
    call MoveCobra
    cmp byte ptr [gameOver], 1
    je end_game_loop
    call LimparBuffer
    call DesenhaBordas
    call DesenhaCobra
    call DesenhaComida
    call EcraBuffer
    mov rcx, GAME_SPEED
    call Sleep
    jmp game_loop
end_game_loop:
    call EcraGameOver
    call getchar
    xor rcx, rcx
    call ExitProcess
main endp

end