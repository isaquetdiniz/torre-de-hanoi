# Ambiente Linux x86-64 com NASM, ld e gcc (o programa usa syscalls do Linux 64 bits)
FROM --platform=linux/amd64 debian:stable-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends nasm binutils gcc libc6-dev \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY hanoi.asm hanoi.c ./

RUN nasm -f elf64 hanoi.asm -o hanoi.o \
 && ld hanoi.o -o hanoi \
 && gcc hanoi.c -o hanoi_c

CMD ["./hanoi"]
