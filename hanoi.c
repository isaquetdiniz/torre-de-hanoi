// Torre de Hanoi - versao de referencia em C.
//
// Escrita de proposito "no estilo assembly" para servir de mapa para o hanoi.asm:
//   - usa read()/write()/_exit(), que sao exatamente as syscalls do Linux
//     usadas no assembly (sem printf/scanf);
//   - a mensagem de movimento e um modelo fixo cujos bytes sao trocados;
//   - as funcoes tem os mesmos nomes e parametros do assembly.
//
// Compilar e executar:  gcc hanoi.c -o hanoi_c && ./hanoi_c

#include <unistd.h>

char prompt[] = "Digite o numero de discos (1-9): ";
char erro[]   = "Entrada invalida! Digite um unico algarismo de 1 a 9.\n";
char titulo[] = "Algoritmo da Torre de Hanoi com 0 discos\n";
char msg[]    = "Mova disco 0 da Torre A para a Torre C\n";
char fim[]    = "Concluido!\n";

// Posicoes dos bytes que mudam (no asm sao os rotulos titulo_num, msg_disco...)
#define TITULO_NUM 32
#define MSG_DISCO  11
#define MSG_ORIG   22
#define MSG_DEST   37

char entrada[16];

// imprime_movimento: preenche o modelo e escreve na tela
void imprime_movimento(long disco, char origem, char destino) {
    msg[MSG_DISCO] = disco + '0';               // numero -> caractere ASCII
    msg[MSG_ORIG]  = origem;
    msg[MSG_DEST]  = destino;
    write(1, msg, sizeof(msg) - 1);             // syscall write (rax=1)
}

// hanoi: procedimento recursivo
void hanoi(long n, char origem, char destino, char auxiliar) {
    if (n == 0) return;                         // caso base
    hanoi(n - 1, origem, auxiliar, destino);    // tira n-1 discos do caminho
    imprime_movimento(n, origem, destino);      // move o maior disco
    hanoi(n - 1, auxiliar, destino, origem);    // poe n-1 discos em cima dele
}

int main(void) {   // no asm: _start
    char c;
    for (;;) {
        write(1, prompt, sizeof(prompt) - 1);           // syscall write
        long lidos = read(0, entrada, sizeof(entrada)); // syscall read (rax=0)
        if (lidos < 1) _exit(0);                        // EOF/erro -> encerra

        c = entrada[0];
        if (c >= '1' && c <= '9' && (lidos == 1 || entrada[1] == '\n'))
            break;                                      // entrada valida
        write(1, erro, sizeof(erro) - 1);               // invalida: pergunta de novo
    }

    titulo[TITULO_NUM] = c;
    write(1, titulo, sizeof(titulo) - 1);

    hanoi(c - '0', 'A', 'C', 'B');

    write(1, fim, sizeof(fim) - 1);
    _exit(0);                                           // syscall exit (rax=60)
}
