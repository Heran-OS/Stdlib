# ========================================
# Stdlib - Extended Standard Library Makefile
# ========================================

# --- Tools ---
ZIG := zig
APP := stdlib-test
SRC := src/main.zig

# --- Directories ---
BUILD_DIR := zig-out
TEST_DIR := tests
CACHE_DIR := .zig-cache

# --- Colors ---
RED := \033[0;31m
GREEN := \033[0;32m
YELLOW := \033[0;33m
BLUE := \033[0;34m
NC := \033[0m

# --- Known targets ---
KNOWN_TARGETS := build build-exe run build-run \
                 test test-unit test-all clean distclean help

# --- Default target ---
.PHONY: all
all: build

# --- Create directories ---
$(BUILD_DIR):
	@mkdir -p $(BUILD_DIR)

# --- Init ---
.PHONY: init
init:
	@printf "$(BLUE)Initializing build directories...$(NC)\n"
	@rm -rf $(BUILD_DIR) $(CACHE_DIR)

# --- Build single-file executable ---
.PHONY: build-exe
build-exe: $(BUILD_DIR)
	@printf "$(BLUE)Building $(APP) (standalone)...$(NC)\n"
	@$(ZIG) build-exe $(SRC) --name $(APP) -femit-bin=$(APP)
	@printf "$(GREEN)✓ Build-exe complete!$(NC)\n"

# --- Build project with zig build ---
.PHONY: build
build: $(BUILD_DIR)
	@printf "$(BLUE)Building $(APP) (zig build)...$(NC)\n"
	@$(ZIG) build
	@printf "$(GREEN)✓ Build complete!$(NC)\n"

# --- Run ---
.PHONY: run
run:
	@printf "$(BLUE)Running $(APP)...$(NC)\n"
	@$(ZIG) build run -- $(ARGS)

# --- Zig build run via shell ---
.PHONY: build-run
build-run:
	@printf "$(BLUE)Running 'zig build run'...$(NC)\n"
	@$(ZIG) build run -- $(ARGS)

# --- Unit tests ---
.PHONY: test-unit
test-unit:
	@printf "$(BLUE)Running unit tests...$(NC)\n"
	@$(ZIG) build test --summary all -- --test-filter "unit" 

.PHONY: test-integration
test-integration:
	@printf "$(BLUE)Running integration tests...$(NC)\n"
	@$(ZIG) build test -- --test-filter "integration" --summary all

# --- All tests ---
.PHONY: test-all
test-all:
	@printf "$(BLUE)Running all tests...$(NC)\n"
	@$(ZIG) build test --summary all

# --- Test alias ---
.PHONY: test
test: test-all

# --- Syntax check ---
.PHONY: check
check:
	@printf "$(BLUE)Checking syntax...$(NC)\n"
	@$(ZIG) build-exe $(SRC) --name /dev/null
	@printf "$(GREEN)✓ Syntax check complete!$(NC)\n"

# --- Clean ---
.PHONY: clean
clean:
	@printf "$(BLUE)Cleaning build artifacts...$(NC)\n"
	@rm -rf $(BUILD_DIR) $(CACHE_DIR)
	@rm -f $(APP)
	@printf "$(GREEN)✓ Clean complete!$(NC)\n"

# --- Deep clean ---
.PHONY: distclean
distclean: clean
	@printf "$(BLUE)Deep cleaning...$(NC)\n"
	@rm -rf zig-cache
	@printf "$(GREEN)✓ Deep clean complete!$(NC)\n"

# --- Help ---
.PHONY: help
help:
	@printf "$(BLUE)Stdlib - Extended Standard Library Makefile$(NC)\n"
	@printf "==========================================\n"
	@printf "Main targets:\n"
	@printf "  make build            - Build project via 'zig build'\n"
	@printf "  make build-exe        - Build standalone executable\n"
	@printf "  make run              - Build and run executable\n"
	@printf "  make build-run        - Run via 'zig build run'\n"
	@printf "  make test             - Run all tests (alias)\n"
	@printf "  make test-unit        - Run unit tests only\n"
	@printf "  make test-integration - Run integration tests only\n"
	@printf "  make test-all         - Run all tests\n"
	@printf "  make check            - Syntax check\n"
	@printf "  make clean            - Remove build artifacts\n"
	@printf "  make distclean        - Deep clean\n"
	@printf "  make help             - Show this help\n"
