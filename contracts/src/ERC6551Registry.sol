// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC6551Account} from "./ERC6551Account.sol";

/// @notice ERC-6551 registry interface (EIP-6551).
interface IERC6551Registry {
    event ERC6551AccountCreated(
        address indexed account, address indexed tokenContract, uint256 indexed tokenId, uint256 salt
    );

    function createAccount(address tokenContract, uint256 tokenId, uint256 salt, address implementation)
        external
        returns (address);
    function accountOf(address tokenContract, uint256 tokenId, uint256 salt, address implementation, uint256 chainId)
        external
        view
        returns (address);
}

/// @notice Minimal ERC-6551 registry: deterministic CREATE2 token-bound accounts.
///
///         Address derivation follows EIP-6551: the CREATE2 salt is
///         `keccak256(abi.encodePacked(tokenContract, chainId, tokenId, salt))` and the
///         init code is the account creation code plus its constructor arguments.
///         `createAccount` is idempotent — calling it twice returns the same account.
///
/// @dev Accounts deployed here are self-contained (see ERC6551Account). The
///      `implementation` parameter is reserved for interface compatibility and must be
///      `address(0)`; `accountOf` still computes the address for any value so callers
///      can derive addresses off-chain exactly as the EIP specifies, given the
///      constructor-argument encoding used by this registry.
contract ERC6551Registry is IERC6551Registry {
    error UnsupportedImplementation(address implementation);

    function createAccount(address tokenContract, uint256 tokenId, uint256 salt, address implementation)
        external
        returns (address account)
    {
        if (implementation != address(0)) revert UnsupportedImplementation(implementation);
        account = accountOf(tokenContract, tokenId, salt, implementation, block.chainid);
        if (account.code.length == 0) {
            new ERC6551Account{salt: _saltHash(tokenContract, block.chainid, tokenId, salt)}(
                block.chainid, tokenContract, tokenId, salt, implementation
            );
            emit ERC6551AccountCreated(account, tokenContract, tokenId, salt);
        }
    }

    function accountOf(
        address tokenContract,
        uint256 tokenId,
        uint256 salt,
        address implementation,
        uint256 chainId
    ) public view returns (address) {
        bytes memory creationCode = abi.encodePacked(
            type(ERC6551Account).creationCode, abi.encode(chainId, tokenContract, tokenId, salt, implementation)
        );
        bytes32 hash = keccak256(
            abi.encodePacked(
                bytes1(0xff), address(this), _saltHash(tokenContract, chainId, tokenId, salt), keccak256(creationCode)
            )
        );
        return address(uint160(uint256(hash)));
    }

    function _saltHash(address tokenContract, uint256 chainId, uint256 tokenId, uint256 salt)
        private
        pure
        returns (bytes32)
    {
        return keccak256(abi.encodePacked(tokenContract, chainId, tokenId, salt));
    }
}
