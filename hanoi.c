// Torre de Hanoi - versao de referencia em C (o hanoi.asm e a traducao deste codigo).
// Compilar e executar:  gcc hanoi.c -o hanoi_c && ./hanoi_c

#include <stdio.h>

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
        fflush(stdout);
        if (fgets(entrada, sizeof(entrada), stdin) == NULL) return 0; // fim da entrada

        if (entrada[0] >= '1' && entrada[0] <= '9' &&
            (entrada[1] == '\n' || entrada[1] == '\0'))
            break;
        printf("Entrada invalida! Digite um unico algarismo de 1 a 9.\n");
    }

    int n = entrada[0] - '0';                   // caractere '3' -> numero 3

    printf("Algoritmo da Torre de Hanoi com %d discos\n", n);
    hanoi(n, 'A', 'C', 'B');
    printf("Concluido!\n");
    return 0;
}
