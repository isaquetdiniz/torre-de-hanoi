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

; -----------------------------------------------------------------------------
; .data: dados com valor inicial (leitura e escrita)
; db = "define byte": grava os bytes do texto na memoria
; equ $ - nome = tamanho do texto ($ e o endereco atual, calculado na montagem)
; 10 = codigo ASCII da quebra de linha ('\n')
; -----------------------------------------------------------------------------
section .data
    prompt      db  "Digite o numero de discos (1-9): "        ; pergunta inicial
    prompt_len  equ $ - prompt                                 ; tamanho da pergunta

    erro        db  "Entrada invalida! Digite um unico algarismo de 1 a 9.", 10 ; msg de erro + '\n'
    erro_len    equ $ - erro                                   ; tamanho da msg de erro

    ; "Algoritmo da Torre de Hanoi com N discos"
    titulo      db  "Algoritmo da Torre de Hanoi com "         ; inicio do titulo
    titulo_num  db  "0"                     ; byte trocado pelo N digitado
                db  " discos", 10           ; fim do titulo + '\n'
    titulo_len  equ $ - titulo              ; tamanho do titulo inteiro

    ; "Mova disco X da Torre Y para a Torre Z" - modelo preenchido a cada movimento
    msg         db  "Mova disco "           ; parte fixa
    msg_disco   db  "0"                     ; byte trocado pelo numero do disco
                db  " da Torre "            ; parte fixa
    msg_orig    db  "A"                     ; byte trocado pela torre de origem
                db  " para a Torre "        ; parte fixa
    msg_dest    db  "C"                     ; byte trocado pela torre de destino
                db  10                      ; '\n'
    msg_len     equ $ - msg                 ; tamanho da mensagem inteira

    fim         db  "Concluido!", 10        ; mensagem final + '\n'
    fim_len     equ $ - fim                 ; tamanho da mensagem final

; -----------------------------------------------------------------------------
; .bss: espaco reservado sem valor inicial (o Linux entrega zerado)
; -----------------------------------------------------------------------------
section .bss
    entrada     resb 16                     ; reserva 16 bytes para o que o usuario digitar

; -----------------------------------------------------------------------------
; .text: instrucoes do programa (leitura e execucao)
; -----------------------------------------------------------------------------
section .text
    global _start                           ; exporta _start para o ld (inicio do programa)

; -----------------------------------------------------------------------------
; _start: ponto de entrada do programa
; Usa bl (byte baixo do rbx) para guardar o caractere digitado, porque o rbx
; nao e usado nem alterado pelas syscalls.
; -----------------------------------------------------------------------------
_start:                                     ; C: int main(void) {
.ler:                                       ; C: while (1) {
    ; C: printf("Digite o numero de discos (1-9): ");
    mov     rax, 1                          ; numero da syscall write
    mov     rdi, 1                          ; descritor 1 = tela (stdout)
    mov     rsi, prompt                     ; endereco do texto
    mov     rdx, prompt_len                 ; quantidade de bytes
    syscall                                 ; chama o kernel: escreve a pergunta

    ; C: scanf("%d", &n);  -> aqui: le os bytes crus da linha digitada
    mov     rax, 0                          ; numero da syscall read
    mov     rdi, 0                          ; descritor 0 = teclado (stdin)
    mov     rsi, entrada                    ; onde guardar os bytes lidos
    mov     rdx, 16                         ; maximo de bytes a ler
    syscall                                 ; chama o kernel; rax = bytes lidos

    cmp     rax, 1                          ; C: if (r == EOF) return 0;
    jl      .sair                           ; leu menos de 1 byte (fim/erro) -> encerra

    ; C: if (r == 1 && n >= 1 && n <= 9) break;
    ; Sem scanf, validamos os bytes: um unico caractere de '1' a '9' seguido de Enter
    mov     bl, [entrada]                   ; bl = 1o caractere digitado
    cmp     bl, '1'                         ; compara com '1'
    jb      .invalido                       ; menor que '1' -> invalido
    cmp     bl, '9'                         ; compara com '9'
    ja      .invalido                       ; maior que '9' -> invalido

    cmp     rax, 1                          ; leu so 1 byte (sem Enter)?
    je      .valido                         ; sim -> e um unico algarismo, valido
    cmp     byte [entrada + 1], 10          ; o 2o byte e o Enter ('\n')?
    je      .valido                         ; sim -> unico algarismo, valido
                                            ; senao cai em .invalido (ex.: "12")

.invalido:
    ; C: printf("Entrada invalida! ...\n");  e volta ao inicio do while
    mov     rax, 1                          ; numero da syscall write
    mov     rdi, 1                          ; descritor 1 = tela
    mov     rsi, erro                       ; endereco da mensagem de erro
    mov     rdx, erro_len                   ; tamanho da mensagem
    syscall                                 ; escreve o erro
    jmp     .ler                            ; pergunta de novo

.valido:
    ; C: printf("Algoritmo da Torre de Hanoi com %d discos\n", n);
    mov     [titulo_num], bl                ; poe o caractere digitado no titulo (faz o %d)
    mov     rax, 1                          ; numero da syscall write
    mov     rdi, 1                          ; descritor 1 = tela
    mov     rsi, titulo                     ; endereco do titulo
    mov     rdx, titulo_len                 ; tamanho do titulo
    syscall                                 ; escreve o titulo (rbx nao e alterado)

    ; C: hanoi(n, 'A', 'C', 'B');
    movzx   rdi, bl                         ; rdi = caractere, com os bits de cima zerados
    sub     rdi, '0'                        ; caractere -> numero ('3' - '0' = 51 - 48 = 3)
    mov     rsi, 'A'                        ; 2o parametro: origem = 'A'
    mov     rdx, 'C'                        ; 3o parametro: destino = 'C'
    mov     rcx, 'B'                        ; 4o parametro: auxiliar = 'B'
    call    hanoi                           ; empilha o retorno e salta para hanoi

    ; C: printf("Concluido!\n");
    mov     rax, 1                          ; numero da syscall write
    mov     rdi, 1                          ; descritor 1 = tela
    mov     rsi, fim                        ; endereco de "Concluido!"
    mov     rdx, fim_len                    ; tamanho da mensagem
    syscall                                 ; escreve a mensagem final

.sair:
    ; C: return 0;
    mov     rax, 60                         ; numero da syscall exit
    xor     rdi, rdi                        ; rdi = 0 (codigo de saida: sucesso)
    syscall                                 ; encerra o programa (nao retorna)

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
    test    rdi, rdi                        ; C: if (n == 0) return;  (liga a flag ZF se n == 0)
    jz      .retorna                        ; n == 0 -> caso base, so retorna

    push    rbp                             ; prologo: salva o rbp de quem chamou
    mov     rbp, rsp                        ; rbp = ancora fixa deste quadro
    push    rdi                             ; [rbp-8]  guarda n
    push    rsi                             ; [rbp-16] guarda origem
    push    rdx                             ; [rbp-24] guarda destino
    push    rcx                             ; [rbp-32] guarda auxiliar

    ; C: hanoi(n - 1, origem, auxiliar, destino);
    dec     rdi                             ; 1o parametro: n - 1
                                            ; 2o parametro: origem (rsi nao mudou)
    mov     rdx, [rbp-32]                   ; 3o parametro: destino = auxiliar
    mov     rcx, [rbp-24]                   ; 4o parametro: auxiliar = destino
    call    hanoi                           ; chamada recursiva

    ; C: printf("Mova disco %d da Torre %c para a Torre %c\n", n, origem, destino);
    mov     rdi, [rbp-8]                    ; rele n da pilha
    mov     rsi, [rbp-16]                   ; rele origem da pilha
    mov     rdx, [rbp-24]                   ; rele destino da pilha
    call    imprime_movimento               ; imprime o movimento do disco n

    ; C: hanoi(n - 1, auxiliar, destino, origem);
    mov     rdi, [rbp-8]                    ; rele n
    dec     rdi                             ; 1o parametro: n - 1
    mov     rsi, [rbp-32]                   ; 2o parametro: origem = auxiliar
    mov     rdx, [rbp-24]                   ; 3o parametro: destino = destino
    mov     rcx, [rbp-16]                   ; 4o parametro: auxiliar = origem
    call    hanoi                           ; chamada recursiva

    mov     rsp, rbp                        ; epilogo: descarta os 4 parametros salvos
    pop     rbp                             ; restaura o rbp de quem chamou
.retorna:
    ret                                     ; desempilha o endereco de retorno e volta

; -----------------------------------------------------------------------------
; imprime_movimento(disco, origem, destino)
;   dil = numero do disco (1-9), sil = origem, dl = destino
;   (dil, sil e dl sao o byte baixo de rdi, rsi e rdx)
; Equivale ao printf("Mova disco %d da Torre %c para a Torre %c\n", ...) do C.
; Sem printf, fazemos o trabalho dele: a mensagem "msg" ja esta pronta na
; memoria e so trocamos os 3 bytes que mudam (%d, %c, %c), depois um write.
; -----------------------------------------------------------------------------
imprime_movimento:
    add     dil, '0'                        ; numero -> caractere ASCII (3 -> '3')
    mov     [msg_disco], dil                ; faz o %d: grava o disco na mensagem
    mov     [msg_orig], sil                 ; faz o 1o %c: grava a origem
    mov     [msg_dest], dl                  ; faz o 2o %c: grava o destino

    mov     rax, 1                          ; numero da syscall write
    mov     rdi, 1                          ; descritor 1 = tela
    mov     rsi, msg                        ; endereco da mensagem
    mov     rdx, msg_len                    ; tamanho da mensagem
    syscall                                 ; escreve "Mova disco ..." (destroi rcx e r11)
    ret                                     ; volta para o hanoi
