// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {SwapModule} from "../src/SwapModule.sol";

/// @title Script de deployment para SwapModule en Tenderly
/// @notice Despliega el contrato SwapModule en Tenderly Virtual Network
contract DeployScript is Script {
    // Factory de Uniswap V2 en Mainnet (para usar en Tenderly fork)
    // Dirección del Uniswap V2 Factory en Mainnet
    address constant UNISWAP_V2_FACTORY_MAINNET =
        0x5C69bEe701ef814a2B6a3EDD4B1652CB9cc5aA6f;

    function run() external {
        // Usar wallet guardada (cuando se usa --account) o PRIVATE_KEY del .env
        try vm.envUint("PRIVATE_KEY") returns (uint256 privateKey) {
            vm.startBroadcast(privateKey);
        } catch {
            // Si no hay PRIVATE_KEY, usar wallet guardada (--account flag)
            vm.startBroadcast();
        }

        address deployer = msg.sender;
        uint256 deployerBalance = deployer.balance;

        console.log("=== Deploying SwapModule on Tenderly ===");
        console.log("Deploying from:", deployer);
        console.log("Deployer balance:", deployerBalance / 1e18, "ETH");
        console.log(
            "Uniswap V2 Factory (Mainnet):",
            UNISWAP_V2_FACTORY_MAINNET
        );

        // Desplegar SwapModule
        SwapModule swapModule = new SwapModule(UNISWAP_V2_FACTORY_MAINNET);

        console.log("SwapModule deployed successfully!");
        console.log("Contract address:", address(swapModule));

        // Verificar deployment
        address factory = address(swapModule.FACTORY());
        console.log("Verification - Factory address:", factory);
        assert(factory == UNISWAP_V2_FACTORY_MAINNET);
        console.log("Deployment verified!");

        console.log("\n=== Deployment Summary ===");
        console.log("Network: Tenderly Virtual Network");
        console.log("SwapModule:", address(swapModule));
        console.log("Uniswap V2 Factory:", factory);

        vm.stopBroadcast();
    }
}
