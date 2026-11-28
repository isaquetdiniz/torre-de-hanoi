# Torre de Hanoi em Assembly x86-64 (NASM)

Trabalho opcional de Arquitetura e Organização de Computadores: resolve a Torre de Hanoi
com um **procedimento recursivo** em Assembly x86-64 e lê do usuário o número de discos (1 a 9).

| Arquivo | O que é |
|---|---|
| `hanoi.c` | Solução em C (alto nível), para entender o algoritmo antes do assembly |
| `hanoi.asm` | **A entrega.** Tradução para NASM, com cada bloco marcado com `; C: ...` |

## Requisitos da máquina

O programa usa **syscalls do Linux x86-64** (`read`, `write`, `exit`). Ou seja, ele só roda em:

- **Linux x86-64** (Intel/AMD) com `nasm` e `ld` instalados (`sudo apt install nasm binutils`), ou
- **Compilador online** recomendado pela professora: https://www.tutorialspoint.com/compilers/online-assembly-compiler.htm
  (ele roda NASM em Linux 64 bits, então é compatível)

Ele **não** roda direto no macOS (syscalls diferentes, e Mac M1+ é ARM), nem no Windows/TASM
(a sintaxe e as chamadas do DOS são outras). No Mac/Windows, use Docker:

```sh
docker compose build                       # monta o asm e compila o C dentro de um Linux x86-64
docker compose run --rm hanoi              # roda a versão Assembly
docker compose run --rm hanoi ./hanoi_c    # roda a versão C
```

Depois de editar o `.asm` ou o `.c`, rode `docker compose build` de novo.

## Como executar

```sh
nasm -f elf64 hanoi.asm -o hanoi.o   # monta: .asm -> objeto ELF 64 bits
ld hanoi.o -o hanoi                  # liga: objeto -> executável (entrada em _start)
./hanoi
```

Versão C, para comparar: `gcc hanoi.c -o hanoi_c && ./hanoi_c`. Para N=1..9 as duas saídas são idênticas.

> No compilador online, o número de discos vai na caixa **STDIN** antes de clicar em Execute.

## Passo a passo para entender

### 1. O algoritmo

Para mover `n` discos da origem para o destino:

1. mova `n-1` discos da origem para a **auxiliar** (tira eles do caminho)
2. mova o disco `n` (o maior) da origem para o destino
3. mova os `n-1` discos da auxiliar para o destino (em cima do maior)

Caso base: `n == 0`, não faz nada. Total de movimentos: `2^n - 1` (3 discos = 7, 9 discos = 511).

### 2. A versão C (`hanoi.c`)

```c
void hanoi(int n, char origem, char destino, char auxiliar) {
    if (n == 0) return;
    hanoi(n - 1, origem, auxiliar, destino);
    printf("Mova disco %d da Torre %c para a Torre %c\n", n, origem, destino);
    hanoi(n - 1, auxiliar, destino, origem);
}
```

O `main` lê o número com `scanf`, valida (1 a 9) e chama `hanoi(n, 'A', 'C', 'B')`.

### 3. Tradução C → Assembly

A recursão traduz direto. A diferença está na entrada e saída: no assembly não usamos a
biblioteca do C, então não existe `printf` nem `scanf`. Falamos direto com o sistema
operacional via `syscall` (`write` para escrever, `read` para ler).

**Como o `printf` vira assembly:** o `printf` monta o texto trocando `%d` e `%c` por valores.
No asm fazemos isso à mão. A mensagem já está pronta na memória:

```
msg: "Mova disco 0 da Torre A para a Torre C\n"
                 ^          ^              ^
             msg_disco   msg_orig       msg_dest
```

e a cada movimento só trocamos esses 3 bytes (`mov [msg_disco], dil` etc.) e chamamos `write`.
O mesmo vale para o número no título.

| C | Assembly |
|---|---|
| parâmetros `n, origem, destino, auxiliar` | registradores `rdi, rsi, rdx, rcx` (convenção System V do Linux) |
| `if (n == 0) return;` | `test rdi, rdi` / `jz .retorna` |
| chamar `hanoi(...)` | colocar argumentos nos registradores + `call hanoi` |
| variáveis locais da função | stack frame: `push rbp` / `mov rbp, rsp` / `push` dos parâmetros |
| `printf("Mova disco %d ...", n, origem, destino)` | `call imprime_movimento`: troca 3 bytes de `msg` + syscall `write` |
| `printf("texto fixo")` | `mov rax,1` / `mov rdi,1` / `mov rsi,texto` / `mov rdx,tamanho` / `syscall` |
| `scanf("%d", &n)` | `mov rax,0` / `mov rdi,0` / `mov rsi,entrada` / `mov rdx,16` / `syscall` (read: lê os bytes crus) + validação manual |
| conversão texto → número (o `scanf` faz sozinho) | `movzx rdi, bl` / `sub rdi, '0'` |
| `return 0` no `main` | `mov rax,60` / `xor rdi,rdi` / `syscall` (exit) |
| `int main` | `_start` (sem libc, o `ld` começa a execução aqui) |

### 4. Syscalls do Linux usadas

| Syscall | `rax` | `rdi` | `rsi` | `rdx` | Retorno em `rax` |
|---|---|---|---|---|---|
| `read`  | 0  | 0 (teclado/stdin) | endereço do buffer | tamanho máximo | bytes lidos |
| `write` | 1  | 1 (tela/stdout)   | endereço do texto  | tamanho        | bytes escritos |
| `exit`  | 60 | código de saída   | | | |

Atenção: a instrução `syscall` **destrói `rcx` e `r11`**. Por isso o `hanoi` não confia nos
registradores depois de uma chamada e relê os parâmetros da pilha.

### 5. Uso da pilha (o ponto mais importante da apresentação)

Cada chamada de `hanoi` com `n > 0` monta este quadro (a pilha cresce para endereços menores):

```
endereços maiores
  ┌──────────────────────┐
  │ endereço de retorno  │  [rbp+8]   <- empilhado pelo "call hanoi"
  ├──────────────────────┤
  │ rbp antigo           │  [rbp]     <- push rbp
  ├──────────────────────┤
  │ n                    │  [rbp-8]   <- push rdi
  │ origem               │  [rbp-16]  <- push rsi
  │ destino              │  [rbp-24]  <- push rdx
  │ auxiliar             │  [rbp-32]  <- push rcx   (rsp aponta aqui)
  └──────────────────────┘
endereços menores
```

Por que salvar os parâmetros? A primeira chamada recursiva sobrescreve `rdi/rsi/rdx/rcx`.
Sem a cópia na pilha, a função não saberia mais qual era o seu `n` nem suas torres.
No fim, `mov rsp, rbp` / `pop rbp` / `ret` desfaz o quadro e volta para quem chamou.

Com N discos a recursão chega a N+1 níveis, e cada nível usa 48 bytes (retorno + rbp + 4 parâmetros).
Com N=9 isso dá menos de 500 bytes de pilha.

Exemplo com N=2, `hanoi(2,A,C,B)`:

```
hanoi(2,A,C,B)
├─ hanoi(1,A,B,C)
│  ├─ hanoi(0,...)  retorna
│  ├─ "Mova disco 1 da Torre A para a Torre B"
│  └─ hanoi(0,...)  retorna
├─ "Mova disco 2 da Torre A para a Torre C"
└─ hanoi(1,B,C,A)
   ├─ hanoi(0,...)  retorna
   ├─ "Mova disco 1 da Torre B para a Torre C"
   └─ hanoi(0,...)  retorna
```

### 6. Leitura e validação da entrada

`read` devolve o que o usuário digitou **com o Enter**, ex.: `"3\n"` (2 bytes). A entrada é aceita se:

- o 1º caractere está entre `'1'` e `'9'`, e
- leu só 1 byte **ou** o 2º byte é `'\n'` (garante um único algarismo).

Caso contrário mostra erro e pergunta de novo. O dígito ASCII vira número com `sub rdi, '0'`
(`'3'` = 51, `'0'` = 48, 51 - 48 = 3), e o número volta a ser ASCII com `add dil, '0'` na hora de imprimir.

## Exemplo de saída

```
Digite o numero de discos (1-9): 3
Algoritmo da Torre de Hanoi com 3 discos
Mova disco 1 da Torre A para a Torre C
Mova disco 2 da Torre A para a Torre B
Mova disco 1 da Torre C para a Torre B
Mova disco 3 da Torre A para a Torre C
Mova disco 1 da Torre B para a Torre A
Mova disco 2 da Torre B para a Torre C
Mova disco 1 da Torre A para a Torre C
Concluido!
```
