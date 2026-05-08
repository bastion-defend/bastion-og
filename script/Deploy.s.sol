// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import { Script, console } from "forge-std/Script.sol";
import { BastionPolicy } from "../src/BastionPolicy.sol";
import { BastionAudit } from "../src/BastionAudit.sol";
import { BastionFirewall } from "../src/BastionFirewall.sol";
import { BastionAgentID } from "../src/BastionAgentID.sol";
import { IBastionPolicy } from "../src/interfaces/IBastionPolicy.sol";
import { IBastionAudit } from "../src/interfaces/IBastionAudit.sol";

/// @title DeployBastion0G
/// @notice Deploy Bastion protocol to 0G Chain (Galileo Testnet / Mainnet).
/// Usage:
///   forge script script/Deploy.s.sol --rpc-url og_testnet --broadcast -vvvv
///   forge script script/Deploy.s.sol --rpc-url og_mainnet --broadcast --verify -vvvv
contract DeployBastion0G is Script {
    function run() external {
        uint deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("Deployer:", deployer);
        console.log("Chain ID:", block.chainid);
        console.log("RPC:", vm.envOr("OG_RPC_URL", string("https://evmrpc-testnet.0g.ai")));

        vm.startBroadcast(deployerPrivateKey);

        // 1. Agent ID
        BastionAgentID agentId = new BastionAgentID();
        console.log("BastionAgentID:", address(agentId));

        // 2. Audit
        BastionAudit audit = new BastionAudit();
        console.log("BastionAudit:", address(audit));

        // 3. Policy
        BastionPolicy policy = new BastionPolicy(deployer);
        console.log("BastionPolicy:", address(policy));

        // 4. Firewall
        BastionFirewall firewall = new BastionFirewall(
            IBastionPolicy(address(policy)), IBastionAudit(address(audit)), deployer
        );
        console.log("BastionFirewall:", address(firewall));

        vm.stopBroadcast();

        console.log("\n=== Bastion on 0G ===");
        console.log("Chain ID:", block.chainid);
        console.log("AgentID:", address(agentId));
        console.log("Audit:", address(audit));
        console.log("Policy:", address(policy));
        console.log("Firewall:", address(firewall));
        console.log("\nExplorer: https://chainscan-galileo.0g.ai");
    }
}
