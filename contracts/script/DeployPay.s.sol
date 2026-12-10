// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SessionVault} from "../src/SessionVault.sol";
import {AevumNames} from "../src/AevumNames.sol";
import {MockUSD8} from "../src/mocks/MockUSD8.sol";

/// @notice Deploys the two Aevum Pay policy contracts.
///   - SessionVault: an owner-funded budget an agent can spend inside hard caps.
///   - AevumNames:   human-readable payment handles (ada -> address).
///
///   Aevum testnet and `make fork`: uses the real tUSD8.
///   `make anvil` (chain 31337) only: deploys MockUSD8 first.
///
///   make deploy-pay-aevum ACCOUNT=deployer
contract DeployPay is Script {
    address constant AEVUM_TUSD8 = 0x456569838f1d43009A91ebA4263147Afd7233483;
    uint256 constant ANVIL_CHAIN = 31337;

    function run() external returns (SessionVault vault, AevumNames names, address token) {
        vm.startBroadcast();
        (, address deployer,) = vm.readCallers();

        if (AEVUM_TUSD8.code.length > 0) {
            token = AEVUM_TUSD8;
        } else {
            require(
                block.chainid == ANVIL_CHAIN, "tUSD8 not found on this chain. Check the RPC (Aevum is 44005)."
            );
            MockUSD8 mock = new MockUSD8();
            mock.mint(deployer, 1_000e6);
            token = address(mock);
        }

        vault = new SessionVault(IERC20(token));
        names = new AevumNames();
        vm.stopBroadcast();

        console.log("chainId      ", block.chainid);
        console.log("token        ", token);
        console.log("SessionVault ", address(vault));
        console.log("AevumNames   ", address(names));
    }
}
