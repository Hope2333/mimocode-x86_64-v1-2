CC       := gcc
CFLAGS   ?= -O2 -pipe
LDFLAGS  ?= -O2
PREFIX   ?= /usr/local

SRC      := src/mimocode.c
BIN      := mimocode

all: $(BIN)

$(BIN): $(SRC)
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $<

install: $(BIN)
	install -d $(DESTDIR)$(PREFIX)/bin
	install -m 755 $(BIN) $(DESTDIR)$(PREFIX)/bin/

clean:
	rm -f $(BIN)

.PHONY: all install clean
