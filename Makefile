# Build of SML bindings to Nuklear on top of sml-allegro.
#
# Compiler: MLton. The C facade (src/ffi/*.c and the sml-allegro facade) is compiled
# by a regular C compiler into object files in build/ and passed to MLton as
# arguments. Allegro flags are taken from pkg-config.
#
# Platforms: Linux and BSD. There are no platform branches.

MLTON ?= mlton
CC ?= cc
BIN := example-bin
TEST_BIN := test-bin
BENCH_BIN := bench-bin

# sml-allegro is linked in its entirety, so all addons that it
# uses are needed. Of these, the Nuklear core needs only core and primitives.
ALLEGRO_PKGS := allegro-5 allegro_image-5 allegro_font-5 allegro_ttf-5 \
  allegro_primitives-5 allegro_color-5 allegro_audio-5 allegro_acodec-5 \
  allegro_memfile-5 allegro_physfs-5 allegro_dialog-5
ALLEGRO_CFLAGS := $(shell pkg-config --cflags $(ALLEGRO_PKGS) 2>/dev/null)
ALLEGRO_LIBS := $(shell pkg-config --libs $(ALLEGRO_PKGS) 2>/dev/null)

SML_ALLEGRO := vendor/sml-allegro

NUKLEAR_INC := -Ivendor/nuklear
CFLAGS := -std=c11 -Wall -Wextra $(NUKLEAR_INC) $(ALLEGRO_CFLAGS)
LD_OPTS := $(addprefix -link-opt ,$(ALLEGRO_LIBS))

# _import/_export require explicit permission in MLton.
MLTON_OPTS := -default-ann 'allowFFI true'

FFI_HEADERS := $(wildcard src/ffi/*.h)
FFI_SOURCES := $(wildcard src/ffi/*.c)
FFI_OBJECTS := $(patsubst src/ffi/%.c,build/%.o,$(FFI_SOURCES))

AL_SOURCES := $(wildcard $(SML_ALLEGRO)/src/ffi/*.c)
AL_OBJECTS := $(patsubst $(SML_ALLEGRO)/src/ffi/%.c,build/al_%.o,$(AL_SOURCES))

OBJECTS := $(FFI_OBJECTS) $(AL_OBJECTS)

SML_SOURCES := sources.mlb src/sources.mlb \
  $(wildcard src/*/*.sig) $(wildcard src/*/*.sml) $(wildcard src/*/*.fun) \
  $(wildcard example/*.sml) $(wildcard test/*.sig) $(wildcard test/*.sml) \
  $(wildcard bench/*.sml)

.PHONY: all test bench clean

all: $(BIN)

test: $(TEST_BIN)
	./$(TEST_BIN)

bench: $(BENCH_BIN)
	./$(BENCH_BIN)

build:
	mkdir -p build

build/%.o: src/ffi/%.c $(FFI_HEADERS) | build
	$(CC) $(CFLAGS) -Isrc/ffi -c $< -o $@

build/al_%.o: $(SML_ALLEGRO)/src/ffi/%.c | build
	$(CC) $(CFLAGS) -I$(SML_ALLEGRO)/src/ffi -c $< -o $@

# MLton options must come before the input files.
$(BIN): $(SML_SOURCES) $(OBJECTS)
	$(MLTON) -output $(BIN) $(MLTON_OPTS) $(LD_OPTS) sources.mlb $(OBJECTS)

$(TEST_BIN): $(SML_SOURCES) $(OBJECTS)
	$(MLTON) -output $(TEST_BIN) $(MLTON_OPTS) $(LD_OPTS) test/sources.mlb \
	  $(OBJECTS)

$(BENCH_BIN): $(SML_SOURCES) $(OBJECTS)
	$(MLTON) -output $(BENCH_BIN) $(MLTON_OPTS) $(LD_OPTS) bench/sources.mlb \
	  $(OBJECTS)

clean:
	rm -rf $(BIN) $(TEST_BIN) $(BENCH_BIN) build
