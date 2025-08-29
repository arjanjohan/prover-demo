# Aptos Move Testing Tools Demo

This project demonstrates four powerful testing and verification tools for Move smart contracts on Aptos:
1. Move Prover - formal verification tool
2. Specification Testing - testing the quality of specifications
3. Move-Smith - fuzzing tool for Move modules
4. Move Mutation Tester - evaluating test suite quality

## Project Structure

```
prover-demo/
├── Move.toml           # Package manifest
├── sources/
│   └── bank.move      # Example module with specifications
├── fuzz/               # Fuzzing configuration
└── spec_tests/         # Specification tests
```

## Prerequisites

1. Install Aptos CLI:
```bash
curl -fsSL "https://aptos.dev/scripts/install_cli.py" | python3
```

2. Install Move Prover dependencies:
```bash
aptos move init-prover
```
See [here](https://aptos.dev/build/cli/setup-cli/install-move-prover#installation-through-aptos-cli-recommended) for a more detailed description to install move prover.

3. Install Move Mutation Tester:
```bash
aptos update move-mutation-test
```

4. Install Rust and Cargo (for Move-Smith):
```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
```

## Example Module

The project includes a simple bank module that demonstrates:
- Basic Move functionality (deposit/withdraw)
- Move Prover specifications
- Specification testing scenarios
- Fuzzing targets
- Mutation testing coverage

## Using Move Prover

1. Run the prover:
```bash
aptos move prove
```

The Move Prover will verify:
- Function preconditions and postconditions
- Invariants
- Abort conditions
- Custom specifications

## Move Mutation Testing

The Move Mutation Tester helps evaluate and improve test quality:

1. Run mutation testing:
```bash
# Run on specific module
move-mutation-test run --coverage --output report.txt --mutate-modules vault

# Run on specific function
move-mutation-test run --coverage --output report.txt --mutate-modules vault --mutate-functions deposit
```

2. Display results:
```bash
# Show coverage report
move-mutation-test display-report coverage --path-to-report report.txt

# Show detailed mutant information
move-mutation-test display-report mutants --modules vault --functions deposit
```

The tool will:
- Generate mutated versions of your code
- Run tests against each mutation
- Report which mutations were caught (killed) by tests
- Identify potential blind spots in test coverage

## Specification Testing

We use specification testing to ensure our specifications are meaningful and catch potential issues:

1. Install move-spec-test:
```bash
cargo install --git https://github.com/aptos-labs/move.git move-spec-test
```

2. Run specification tests:
```bash
move-spec-test sources/bank.move
```

This will:
- Generate mutations of the original code
- Test if specifications catch the mutations
- Report specification coverage

## Move-Smith Fuzzing

Move-Smith helps find edge cases and potential vulnerabilities through fuzzing:

1. Clone and build Move-Smith:
```bash
git clone https://github.com/aptos-labs/move-smith.git
cd move-smith
cargo build
```

2. Run fuzzing:
```bash
cargo fuzz run bank_fuzz
```

The fuzzer will:
- Generate random but valid transactions
- Try to find sequences that violate assertions
- Report any discovered issues

## References

- [Move Prover Guide](https://aptos.dev/build/smart-contracts/prover/prover-guide)
- [Specification Testing Article](https://medium.com/aptoslabs/specification-testing-for-move-3ef8b5ced1f9)
- [Move-Smith Repository](https://github.com/aptos-labs/move-smith)
- [Move Mutation Testing Article](https://medium.com/aptoslabs/mutation-testing-for-move-improve-your-unit-tests-9fb78f271394)