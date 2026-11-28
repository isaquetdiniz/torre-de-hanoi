; =============================================================================
; Torre de Hanoi - NASM x86-64 (Linux)
;
; Traducao do hanoi.c. Cada bloco traz um comentario "; C: ..." com a linha
; equivalente em C. Como nao usamos a biblioteca do C, printf vira uma syscall
; write e o scanf vira uma syscall read, feitas diretamente.
;
; Le o numero de discos N (1 a 9) digitado pelo usuario e imprime todos os
; movimentos para levar os discos da Torre A para a Torre C, usando a Torre B
; como auxiliar. A solucao usa um procedimento recursivo (hanoi).
;
; Montar e executar:
;   nasm -f elf64 hanoi.asm -o hanoi.o
;   ld hanoi.o -o hanoi
;   ./hanoi
;
; Chamadas de sistema (syscalls) do Linux usadas:
;   read  (rax=0)  : rdi=descritor, rsi=buffer, rdx=tamanho
;   write (rax=1)  : rdi=descritor, rsi=buffer, rdx=tamanho
;   exit  (rax=60) : rdi=codigo de saida
; =============================================================================

section .data
    prompt      db  "Digite o numero de discos (1-9): "
    prompt_len  equ $ - prompt

    erro        db  "Entrada invalida! Digite um unico algarismo de 1 a 9.", 10
    erro_len    equ $ - erro

    ; "Algoritmo da Torre de Hanoi com N discos"
    titulo      db  "Algoritmo da Torre de Hanoi com "
    titulo_num  db  "0"                     ; substituido pelo valor de N
                db  " discos", 10
    titulo_len  equ $ - titulo

    ; "Mova disco X da Torre Y para a Torre Z" - modelo preenchido a cada movimento
    msg         db  "Mova disco "
    msg_disco   db  "0"                     ; numero do disco
                db  " da Torre "
    msg_orig    db  "A"                     ; torre de origem
                db  " para a Torre "
    msg_dest    db  "C"                     ; torre de destino
                db  10
    msg_len     equ $ - msg

    fim         db  "Concluido!", 10
    fim_len     equ $ - fim

section .bss
    entrada     resb 16                     ; buffer da leitura do teclado

section .text
    global _start

; -----------------------------------------------------------------------------
; _start: ponto de entrada do programa
; -----------------------------------------------------------------------------
_start:                                     ; C: int main(void) {
.ler:                                       ; C: while (1) {._
    ; C: printf("Digite o numero de discos (1-9): ");
    ; write(1, prompt, prompt_len) - pede o numero de discos
    mov     rax, 1
    mov     rdi, 1
    mov     rsi, prompt
    mov     rdx, prompt_len
    syscall

    ; C: scanf("%d", &n);  -> aqui: le os bytes crus da linha digitada
    ; read(0, entrada, 16) - le a linha digitada; rax = bytes lidos
    mov     rax, 0
    mov     rdi, 0
    mov     rsi, entrada
    mov     rdx, 16
    syscall

    cmp     rax, 1                          ; C: if (r == EOF) return 0;
    jl      .sair

    ; C: if (r == 1 && n >= 1 && n <= 9) break;
    ; Sem scanf, validamos os bytes: um unico caractere de '1' a '9' seguido de Enter
    ; valida: primeiro caractere deve ser '1'..'9'
    mov     bl, [entrada]
    cmp     bl, '1'
    jb      .invalido
    cmp     bl, '9'
    ja      .invalido

    ; e deve ser o unico algarismo: ou leu 1 byte, ou o 2o byte e '\n'
    cmp     rax, 1
    je      .valido
    cmp     byte [entrada + 1], 10
    je      .valido

.invalido:
    ; C: printf("Entrada invalida! ...\n");  e volta ao inicio do while
    mov     rax, 1
    mov     rdi, 1
    mov     rsi, erro
    mov     rdx, erro_len
    syscall
    jmp     .ler

.valido:
    ; C: printf("Algoritmo da Torre de Hanoi com %d discos\n", n);
    ; (o %d e feito trocando o byte titulo_num pelo caractere digitado)
    mov     [titulo_num], bl
    mov     rax, 1
    mov     rdi, 1
    mov     rsi, titulo
    mov     rdx, titulo_len
    syscall

    ; C: hanoi(n, 'A', 'C', 'B');  (antes converte o caractere: n = '3' - '0' = 3)
    movzx   rdi, bl
    sub     rdi, '0'                        ; converte ASCII -> numero
    mov     rsi, 'A'                        ; origem
    mov     rdx, 'C'                        ; destino
    mov     rcx, 'B'                        ; auxiliar
    call    hanoi

    ; C: printf("Concluido!\n");
    mov     rax, 1
    mov     rdi, 1
    mov     rsi, fim
    mov     rdx, fim_len
    syscall

.sair:
    ; C: return 0;
    mov     rax, 60
    xor     rdi, rdi
    syscall

; -----------------------------------------------------------------------------
; hanoi(n, origem, destino, auxiliar) - procedimento recursivo
;   rdi = n (numero de discos)
;   rsi = torre de origem   ('A', 'B' ou 'C')
;   rdx = torre de destino
;   rcx = torre auxiliar
;
; Algoritmo:
;   se n == 0: retorna
;   hanoi(n-1, origem, auxiliar, destino)   ; tira n-1 discos do caminho
;   imprime "Mova disco n de origem para destino"
;   hanoi(n-1, auxiliar, destino, origem)   ; poe n-1 discos sobre o disco n
;
; Uso da pilha: cada chamada cria um quadro (stack frame) com rbp e guarda os
; 4 parametros, pois os registradores sao sobrescritos pelas chamadas
; recursivas e pela syscall (que destroi rcx e r11):
;   [rbp+8]  endereco de retorno (empilhado pelo call)
;   [rbp]    rbp antigo
;   [rbp-8]  n
;   [rbp-16] origem
;   [rbp-24] destino
;   [rbp-32] auxiliar
; -----------------------------------------------------------------------------
hanoi:
    test    rdi, rdi                        ; C: if (n == 0) return;
    jz      .retorna

    push    rbp                             ; prologo: cria o quadro
    mov     rbp, rsp
    push    rdi                             ; [rbp-8]  n
    push    rsi                             ; [rbp-16] origem
    push    rdx                             ; [rbp-24] destino
    push    rcx                             ; [rbp-32] auxiliar

    ; C: hanoi(n - 1, origem, auxiliar, destino);
    dec     rdi
    mov     rdx, [rbp-32]
    mov     rcx, [rbp-24]
    call    hanoi

    ; C: printf("Mova disco %d da Torre %c para a Torre %c\n", n, origem, destino);
    mov     rdi, [rbp-8]
    mov     rsi, [rbp-16]
    mov     rdx, [rbp-24]
    call    imprime_movimento

    ; C: hanoi(n - 1, auxiliar, destino, origem);
    mov     rdi, [rbp-8]
    dec     rdi
    mov     rsi, [rbp-32]
    mov     rdx, [rbp-24]
    mov     rcx, [rbp-16]
    call    hanoi

    mov     rsp, rbp                        ; epilogo: desfaz o quadro
    pop     rbp
.retorna:
    ret

; -----------------------------------------------------------------------------
; imprime_movimento(disco, origem, destino)
;   dil = numero do disco (1-9), sil = origem, dl = destino
; Equivale ao printf("Mova disco %d da Torre %c para a Torre %c\n", ...) do C.
; Sem printf, fazemos o trabalho dele: a mensagem "msg" ja esta pronta na
; memoria e so trocamos os 3 bytes que mudam (%d, %c, %c), depois um write.
; -----------------------------------------------------------------------------
imprime_movimento:
    add     dil, '0'                        ; %d: numero -> caractere ASCII
    mov     [msg_disco], dil
    mov     [msg_orig], sil             ; 1o %c: torre de origem
    mov     [msg_dest], dl              ; 2o %c: torre de destino

    mov     rax, 1
    mov     rdi, 1
    mov     rsi, msg
    mov     rdx, msg_len
    syscall
    ret
