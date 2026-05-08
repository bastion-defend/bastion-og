// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import { ERC721 } from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";

/// @title BastionAgentID
/// @notice 0G Agent ID compatible token for AI agent identity.
/// Each AI agent mints a non-transferable token that stores encrypted
/// metadata, behavior hashes, and ownership proofs on 0G Chain.
/// Compatible with 0G's Agent ID standard: tokenizes intelligence,
/// memory, and behavior of AI agents.
contract BastionAgentID is ERC721, Ownable {
    uint private _nextTokenId;

    struct AgentMetadata {
        string name;
        string modelHash;
        string behaviorHash;
        string encryptedMetadataURI;
        uint registeredAt;
        bool isActive;
    }

    mapping(uint tokenId => AgentMetadata) private _agentMetadata;
    mapping(address owner => uint[] tokenIds) private _ownerTokens;
    mapping(address agent => uint tokenId) private _agentToToken;

    event AgentRegistered(
        uint indexed tokenId, address indexed agent, string name, string modelHash, uint timestamp
    );

    error AgentAlreadyRegistered(address agent);
    error TokenNotTransferable();
    error NotTokenOwner(address caller, uint tokenId);

    constructor() ERC721("Bastion Agent ID", "BAGENT") Ownable(msg.sender) { }

    function registerAgent(
        address agent,
        string calldata name,
        string calldata modelHash,
        string calldata behaviorHash,
        string calldata encryptedMetadataURI
    ) external returns (uint tokenId) {
        if (_agentToToken[agent] != 0) revert AgentAlreadyRegistered(agent);

        tokenId = ++_nextTokenId;
        _safeMint(agent, tokenId);

        _agentMetadata[tokenId] = AgentMetadata({
            name: name,
            modelHash: modelHash,
            behaviorHash: behaviorHash,
            encryptedMetadataURI: encryptedMetadataURI,
            registeredAt: block.timestamp,
            isActive: true
        });

        _agentToToken[agent] = tokenId;
        _ownerTokens[msg.sender].push(tokenId);

        emit AgentRegistered(tokenId, agent, name, modelHash, block.timestamp);
    }

    function getAgentMetadata(
        uint tokenId
    ) external view returns (AgentMetadata memory) {
        return _agentMetadata[tokenId];
    }

    function getTokenId(
        address agent
    ) external view returns (uint) {
        return _agentToToken[agent];
    }

    function isAgentRegistered(
        address agent
    ) external view returns (bool) {
        return _agentToToken[agent] != 0;
    }

    function isAgentActive(
        address agent
    ) external view returns (bool) {
        uint tid = _agentToToken[agent];
        return tid != 0 && _agentMetadata[tid].isActive;
    }

    function deactivateAgent(
        address agent
    ) external {
        uint tid = _agentToToken[agent];
        if (tid == 0) revert();
        if (ownerOf(tid) != msg.sender && owner() != msg.sender) {
            revert NotTokenOwner(msg.sender, tid);
        }
        _agentMetadata[tid].isActive = false;
    }

    function activateAgent(
        address agent
    ) external {
        uint tid = _agentToToken[agent];
        if (tid == 0) revert();
        if (ownerOf(tid) != msg.sender && owner() != msg.sender) {
            revert NotTokenOwner(msg.sender, tid);
        }
        _agentMetadata[tid].isActive = true;
    }

    function getTokensByOwner(
        address owner
    ) external view returns (uint[] memory) {
        return _ownerTokens[owner];
    }

    function totalAgents() external view returns (uint) {
        return _nextTokenId;
    }

    // Non-transferable: agents cannot change ownership
    function _update(
        address to,
        uint tokenId,
        address auth
    ) internal override returns (address) {
        address from = _ownerOf(tokenId);
        if (from != address(0) && to != address(0)) revert TokenNotTransferable();
        return super._update(to, tokenId, auth);
    }
}
