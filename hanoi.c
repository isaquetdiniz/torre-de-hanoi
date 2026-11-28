// Torre de Hanoi - versao de referencia em C (o hanoi.asm e a traducao deste codigo).
// Compilar e executar:  gcc hanoi.c -o hanoi_c && ./hanoi_c

#include <stdio.h>    // printf
#include <unistd.h>   // read (a mesma syscall usada no assembly)

// Move n discos da torre origem para a torre destino, usando a auxiliar.
void hanoi(int n, char origem, char destino, char auxiliar) {
    if (n == 0) return;                         // caso base: nada a mover
    hanoi(n - 1, origem, auxiliar, destino);    // 1) tira os n-1 de cima do caminho
    printf("Mova disco %d da Torre %c para a Torre %c\n", n, origem, destino); // 2) move o maior
    hanoi(n - 1, auxiliar, destino, origem);    // 3) poe os n-1 em cima do maior
}

int main(void) {
    char entrada[16];

    // Le ate o usuario digitar um unico algarismo de 1 a 9
    while (1) {
        printf("Digite o numero de discos (1-9): ");
        fflush(stdout);   // garante que a pergunta aparece antes de esperar a resposta

        // Digitando "3" + Enter, o read recebe 2 bytes: '3' e '\n'
        int lidos = read(0, entrada, sizeof(entrada));   // 0 = teclado (stdin)
        if (lidos < 1) return 0;                          // fim da entrada

        // Valido se: 1o byte e de '1' a '9' E nao veio outro algarismo depois dele
        if (entrada[0] >= '1' && entrada[0] <= '9' &&
            (lidos == 1 || entrada[1] == '\n'))
            break;
        printf("Entrada invalida! Digite um unico algarismo de 1 a 9.\n");
    }

    int n = entrada[0] - '0';                   // caractere '3' -> numero 3

    printf("Algoritmo da Torre de Hanoi com %d discos\n", n);
    hanoi(n, 'A', 'C', 'B');
    printf("Concluido!\n");
    return 0;
}
