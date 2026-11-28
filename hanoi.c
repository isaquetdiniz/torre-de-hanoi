// Torre de Hanoi - solucao em C (alto nivel). O hanoi.asm resolve o mesmo problema
// em baixo nivel, sem a biblioteca do C.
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
    int n, c;

    // Le ate o usuario digitar um numero de 1 a 9
    while (1) {
        printf("Digite o numero de discos (1-9): ");
        int r = scanf("%d", &n);
        if (r == EOF) return 0;                         // fim da entrada
        if (r == 1 && n >= 1 && n <= 9) break;          // leu um numero valido
        printf("Entrada invalida! Digite um unico algarismo de 1 a 9.\n");
        while ((c = getchar()) != '\n' && c != EOF);    // descarta o resto da linha
    }

    printf("Algoritmo da Torre de Hanoi com %d discos\n", n);
    hanoi(n, 'A', 'C', 'B');
    printf("Concluido!\n");
    return 0;
}
