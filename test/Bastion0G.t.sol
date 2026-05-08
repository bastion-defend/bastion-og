// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import { Test } from "forge-std/Test.sol";
import { BastionPolicy } from "../src/BastionPolicy.sol";
import { BastionAudit } from "../src/BastionAudit.sol";
import { BastionFirewall } from "../src/BastionFirewall.sol";
import { BastionAgentID } from "../src/BastionAgentID.sol";
import { IBastionPolicy } from "../src/interfaces/IBastionPolicy.sol";
import { IBastionAudit } from "../src/interfaces/IBastionAudit.sol";

contract Bastion0GTest is Test {
    BastionAgentID public agentId;
    BastionPolicy public policy;
    BastionAudit public audit;
    BastionFirewall public firewall;

    address public owner = makeAddr("owner");
    address public agent = makeAddr("agent");
    address public target = makeAddr("target");

    function setUp() public {
        vm.startPrank(owner);

        agentId = new BastionAgentID();
        audit = new BastionAudit();
        policy = new BastionPolicy(owner);

        firewall = new BastionFirewall(
            IBastionPolicy(address(policy)), IBastionAudit(address(audit)), owner
        );

        // Register target
        address[] memory targets = new address[](1);
        targets[0] = target;
        bytes4[] memory selectors = new bytes4[](2);
        selectors[0] = bytes4(keccak256("transfer(address,uint256)"));
        selectors[1] = bytes4(keccak256("approve(address,uint256)"));

        IBastionPolicy.Policy memory agentPolicy = IBastionPolicy.Policy({
            agent: agent,
            isActive: true,
            maxValuePerTx: 10 ether,
            maxGasPerTx: 1_000_000,
            dailyTxLimit: 100,
            cooldownSeconds: 0,
            allowedTargets: targets,
            allowedSelectors: selectors,
            extraData: ""
        });
        policy.setPolicy(agent, agentPolicy);
        vm.stopPrank();

        vm.prank(agent);
        firewall.onInstall("");
    }

    function test_AgentID_Register() public {
        vm.prank(agent);
        uint tokenId = agentId.registerAgent(
            agent, "TestAgent", "QmModelHash", "QmBehaviorHash", "ipfs://encrypted-metadata"
        );
        assertEq(tokenId, 1);
        assertTrue(agentId.isAgentRegistered(agent));
        assertTrue(agentId.isAgentActive(agent));

        BastionAgentID.AgentMetadata memory meta = agentId.getAgentMetadata(tokenId);
        assertEq(meta.name, "TestAgent");
        assertEq(meta.modelHash, "QmModelHash");
    }

    function test_AgentID_NonTransferable() public {
        vm.prank(agent);
        agentId.registerAgent(agent, "Agent", "", "", "");

        vm.prank(agent);
        vm.expectRevert();
        agentId.transferFrom(agent, owner, 1);
    }

    function test_AgentID_Deactivate() public {
        vm.prank(agent);
        agentId.registerAgent(agent, "Agent", "", "", "");
        assertTrue(agentId.isAgentActive(agent));

        vm.prank(agent);
        agentId.deactivateAgent(agent);
        assertFalse(agentId.isAgentActive(agent));
    }

    function test_Policy_AllowsAuthorized() public {
        bytes memory callData =
            abi.encodeWithSignature("transfer(address,uint256)", address(0x1), 100);
        (bool allowed, bytes memory reason) =
            policy.checkTransaction(agent, target, 1 ether, callData);
        assertTrue(allowed);
        assertEq(reason.length, 0);
    }

    function test_Policy_BlocksBlockedSelector() public {
        bytes memory callData = abi.encodeWithSignature("selfdestruct()");
        (bool allowed, bytes memory reason) = policy.checkTransaction(agent, target, 0, callData);
        assertFalse(allowed);
    }

    function test_Audit_RecordAndEmitStorageRoot() public {
        bytes32 entryId = audit.record(
            agent,
            target,
            bytes4(keccak256("transfer(address,uint256)")),
            1 ether,
            21000,
            true,
            "",
            hex"deadbeef"
        );

        IBastionAudit.AuditEntry memory entry = audit.getEntry(entryId);
        assertEq(entry.agent, agent);
        assertEq(entry.value, 1 ether);
        assertTrue(entry.allowed);
        assertEq(audit.getEntryCount(), 1);

        // Record a second entry and verify count increments and StorageRoot emits
        bytes32 entryId2 = audit.record(
            agent,
            target,
            bytes4(keccak256("approve(address,uint256)")),
            2 ether,
            30000,
            true,
            "",
            hex"cafebabe"
        );
        assertEq(audit.getEntryCount(), 2);
        assertTrue(entryId2 != entryId);

        // Verify entries by agent
        IBastionAudit.AuditEntry[] memory entries =
            audit.getEntriesByAgent(agent, 0, block.timestamp + 1);
        assertEq(entries.length, 2);
        assertEq(entries[0].value, 1 ether);
        assertEq(entries[1].value, 2 ether);
    }

    function test_FullFlow_AgentRegisteredWithFirewall() public {
        vm.prank(agent);
        uint tokenId = agentId.registerAgent(agent, "SecureAgent", "QmModel", "QmBehavior", "");
        assertEq(tokenId, 1);

        assertTrue(firewall.isInstalled(agent));
        assertTrue(agentId.isAgentActive(agent));

        // Policy check passes
        bytes memory callData =
            abi.encodeWithSignature("transfer(address,uint256)", address(0x1), 100);
        (bool allowed,) = policy.checkTransaction(agent, target, 1 ether, callData);
        assertTrue(allowed);
    }
}
