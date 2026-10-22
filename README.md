# Automated Raffle — Chainlink VRF & Foundry

A decentralized raffle smart contract built with **Solidity, Foundry, and Chainlink VRF v2.5**. Participants enter by paying an ETH entrance fee, and a winner is selected using verifiable randomness. The raffle uses Chainlink Automation-compatible upkeep functions to determine when a draw can take place.

This project demonstrates smart contract development, verifiable random number generation, subscription management, deployment scripting, and automated testing.

## Overview

The raffle follows a simple lifecycle:

1. Participants enter the raffle by paying the required entrance fee.
2. The contract records each participant.
3. After the configured time interval, upkeep conditions are checked.
4. The raffle requests a random number from Chainlink VRF.
5. Once the randomness callback is fulfilled, a winner is selected.
6. The winner receives the ETH held by the raffle, and the contract resets for the next round.

## Features

- ETH-based raffle entry.
- Configurable entrance fee and draw interval.
- Verifiable random winner selection using Chainlink VRF v2.5.
- Chainlink Automation-compatible `checkUpkeep` and `performUpkeep` functions.
- Raffle state management using `OPEN` and `CALCULATING`.
- Custom Solidity errors for failure conditions.
- Events for participant entries, randomness requests, and winner announcements.
- Network configuration for local development and Sepolia.
- Deployment and subscription interaction scripts.
- Foundry tests using a mocked VRF coordinator.

## Project Structure

```text
.
├── src/
│   └── Raffle.sol
├── script/
│   ├── DeployRaffle.s.sol
│   ├── HelperConfig.s.sol
│   └── Interaction.s.sol
├── test/
│   ├── unit/
│   │   └── RaffleTest.t.sol
│   └── mocks/
│       └── LinkToken.sol
├── lib/
├── foundry.toml
├── foundry.lock
└── README.md
```


## Smart Contract Architecture

### 1. Raffle.sol

The main contract implements the raffle lifecycle and inherits from Chainlink's `VRFConsumerBaseV2Plus`.

#### Main functions

| Function | Purpose |
|---|---|
| `enterRaffle()` | Accepts a participant's ETH entry fee and records their address. |
| `checkUpkeep()` | Checks whether the raffle can start a draw. |
| `performUpkeep()` | Changes the raffle state and requests verifiable randomness. |
| `fulfillRandomWords()` | Processes the random result, selects the winner, and transfers the prize. |
| `getRaffleState()` | Returns the current raffle state. |
| `getRecentWinner()` | Returns the latest winner's address. |
| `getNumberOfPlayers()` | Returns the number of current participants. |
| `getPlayer()` | Returns a participant's address by index. |
| `getentancefee()` | Returns the configured entrance fee. |
| `getLatestTimeStamp()` | Returns the timestamp of the latest raffle reset. |

#### Raffle states

The contract uses an enum to prevent new entries while a draw is being calculated.

- `OPEN`: Participants can enter the raffle.
- `CALCULATING`: The contract is waiting for the VRF result.

#### Upkeep conditions

A draw is considered ready when all the following conditions are satisfied:

- The raffle is open.
- The configured time interval has passed.
- At least one participant has entered.
- The contract has a positive ETH balance.

The `performUpkeep()` function checks these conditions again before requesting randomness.

#### Random winner selection

Chainlink VRF returns a random word through `fulfillRandomWords()`. The contract uses the random value to choose an index from the participant array.

The winner receives the ETH balance held by the contract, and the participant list and timestamp are reset for the next round.

### 2. DeployRaffle.s.sol

The deployment script coordinates the deployment process:

- Loads network configuration.
- Creates and funds a VRF subscription when the configured subscription ID is zero.
- Deploys the `Raffle` contract.
- Registers the raffle as a VRF subscription consumer.

### 3. HelperConfig.s.sol

`HelperConfig` contains network-specific parameters, including:

- Entrance fee.
- Raffle interval.
- VRF coordinator address.
- Gas lane (key hash).
- Subscription ID.
- Callback gas limit.
- LINK token address.

It includes configuration for Sepolia and Anvil-based local development.

### 4. Interaction.s.sol

This script contains helper contracts for managing the VRF subscription:

- `CreateSubscription`: Creates a VRF subscription.
- `FundSubscription`: Funds the subscription.
- `AddConsumer`: Registers the raffle contract as a consumer.

### 5. LinkToken.sol

A mock LINK token adapted for local testing. It provides token functionality and `transferAndCall`, which can be used to simulate LINK-based subscription funding.

## Getting Started

### Prerequisites

Install:

- [Git](https://git-scm.com/)
- [Foundry](https://getfoundry.sh/)

Check your installation:

```bash
forge --version
cast --version
anvil --version
```

### Installation

Clone the repository:

```bash
git clone https://github.com/ZEINSALLOM/LOTTERY.git
cd LOTTERY
```

Install dependencies:

```bash
forge install
```

Build the project:

```bash
forge build
```

## Testing

Run the test suite:

```bash
forge test
```

For verbose output:

```bash
forge test -vvvv
```

The included tests cover important raffle behaviors, including:

- Initial raffle state.
- Rejection of entries with insufficient ETH.
- Recording participants.
- Emitting entry events.
- Preventing entries while the raffle is calculating.
- Checking upkeep conditions.
- Reverting when upkeep is not needed.
- Requesting randomness from the mock coordinator.
- Rejecting invalid VRF fulfillment requests.

## Local Development with Anvil

Start a local development chain:

```bash
anvil
```

Use the local network configuration and mock VRF coordinator to test the raffle lifecycle. Ensure the deployment scripts create and configure the local subscription correctly before attempting to enter and draw a winner.

A typical local workflow is:

1. Start Anvil.
2. Deploy the raffle and mock dependencies.
3. Enter the raffle from one or more test accounts.
4. Advance the EVM timestamp past the raffle interval.
5. Call the upkeep function.
6. Fulfill the randomness request through the mock coordinator.
7. Verify the winner, payout, and reset state.

Foundry's `vm.warp()` and `vm.roll()` are useful for simulating elapsed time and block progression in unit tests.

## Sepolia Deployment

Before deploying to Sepolia, make sure you have:

- A Sepolia RPC URL.
- A funded deployer wallet for transaction fees.
- A valid Chainlink VRF v2.5 subscription.
- Sufficient subscription funding.
- The correct VRF coordinator, gas lane, and LINK token addresses.
- The deployed raffle contract registered as a subscription consumer.

Configure credentials securely. Do not commit private keys or secret environment files to Git.

**Deployment note:** The current `DeployRaffle.run()` function is empty. Implement it to invoke `deployRaffle()`, or explicitly invoke the `deployRaffle()` function using Foundry's script signature option. Confirm that the subscription and consumer scripts use the correct coordinator for the target network before broadcasting transactions.

## Security Considerations

- **Randomness:** Use Chainlink VRF responses rather than block timestamps or predictable on-chain values to select winners.
- **Raffle state:** Prevent new entries while randomness is pending.
- **Prize transfer:** The current callback reverts if the winner's ETH transfer fails. A failed transfer can therefore prevent the callback from completing. Consider a pull-payment design for improved payout reliability.
- **Entry fee:** The contract accepts payments greater than or equal to the configured fee. Excess ETH is not refunded.
- **Subscription management:** Confirm that the subscription is funded and the raffle is authorized as a consumer.
- **Network configuration:** Validate chain IDs and addresses before deployment.
- **Testing:** Run unit, integration, and fuzz tests before using the contract on a public network.

## Future Improvements

- Complete the deployment script's `run()` function.
- Add integration tests for successful VRF fulfillment.
- Test prize distribution and raffle reset behavior.
- Add a pull-payment withdrawal mechanism.
- Improve network configuration handling.
- Add automated deployment and verification workflows.
- Integrate and document the upkeep registration process for the selected Chainlink Automation service.

## License

Add a `LICENSE` file to the repository and ensure the license matches the intended use and distribution of the project.
