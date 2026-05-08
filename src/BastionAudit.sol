// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import { EIP712 } from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import { IBastionAudit } from "./interfaces/IBastionAudit.sol";

/// @title BastionAudit
/// @notice On-chain audit trail with 0G Storage compatibility.
/// Audit entries emit a StorageRoot event that off-chain listeners pick up
/// and persist to 0G's decentralized storage layer for long-term archival.
contract BastionAudit is IBastionAudit, EIP712 {
    bytes32 public constant AUDIT_ENTRY_TYPEHASH = keccak256(
        "AuditEntry(bytes32 id,address agent,address target,bytes4 selector,uint256 value,uint256 gasUsed,bool allowed,bytes reason,uint256 timestamp,uint256 blockNumber)"
    );

    uint private _entryCount;
    mapping(bytes32 entryId => AuditEntry) private _entries;
    mapping(address agent => bytes32[] entryIds) private _agentEntries;
    mapping(bytes32 entryId => uint index) private _agentEntryIndex;

    /// @notice Emitted for off-chain listeners to persist to 0G Storage.
    event StorageRoot(bytes32 indexed entryId, bytes32 storageHash, uint timestamp);

    constructor() EIP712("BastionAudit", "1.0.0") { }

    function record(
        address agent,
        address target,
        bytes4 selector,
        uint value,
        uint gasUsed,
        bool allowed,
        bytes calldata reason,
        bytes calldata signature
    ) external override returns (bytes32 entryId) {
        uint _count = _entryCount;
        entryId = keccak256(
            abi.encodePacked(
                agent, target, selector, value, gasUsed, allowed, reason, block.timestamp, _count
            )
        );

        AuditEntry memory entry = AuditEntry({
            id: entryId,
            agent: agent,
            target: target,
            selector: selector,
            value: value,
            gasUsed: gasUsed,
            allowed: allowed,
            reason: reason,
            timestamp: block.timestamp,
            blockNumber: block.number,
            signature: signature
        });

        _entries[entryId] = entry;
        _agentEntries[agent].push(entryId);
        _agentEntryIndex[entryId] = _agentEntries[agent].length;
        _entryCount = _count + 1;

        emit AuditRecorded(entryId, agent, target, selector, allowed, block.timestamp);

        // Emit storage root for 0G Storage off-chain indexer
        bytes32 storageHash = keccak256(abi.encode(entry));
        emit StorageRoot(entryId, storageHash, block.timestamp);

        return entryId;
    }

    function getEntry(
        bytes32 entryId
    ) external view override returns (AuditEntry memory) {
        return _entries[entryId];
    }

    function getEntriesByAgent(
        address agent,
        uint fromTimestamp,
        uint toTimestamp
    ) external view override returns (AuditEntry[] memory) {
        bytes32[] storage ids = _agentEntries[agent];
        uint count;
        for (uint i = 0; i < ids.length; i++) {
            AuditEntry storage e = _entries[ids[i]];
            if (e.timestamp >= fromTimestamp && e.timestamp <= toTimestamp) count++;
        }
        AuditEntry[] memory results = new AuditEntry[](count);
        uint idx;
        for (uint i = 0; i < ids.length; i++) {
            AuditEntry storage e = _entries[ids[i]];
            if (e.timestamp >= fromTimestamp && e.timestamp <= toTimestamp) {
                results[idx] = e;
                idx++;
            }
        }
        return results;
    }

    function getEntryCount() external view override returns (uint) {
        return _entryCount;
    }

    function getAgentEntryCount(
        address agent
    ) external view returns (uint) {
        return _agentEntries[agent].length;
    }
}
