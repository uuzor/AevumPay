// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {IERC1271} from "@openzeppelin/contracts/interfaces/IERC1271.sol";
import {IERC165} from "@openzeppelin/contracts/interfaces/IERC165.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

/// @notice ERC-6551 token-bound account interface (EIP-6551).
interface IERC6551Account {
    function token() external view returns (uint256 chainId, address tokenContract, uint256 tokenId);
    function owner() external view returns (address);
    function execute(address to, uint256 value, bytes calldata data, uint8 operation)
        external
        payable
        returns (bytes memory);
    function isValidSignature(bytes32 hash, bytes memory signature) external view returns (bytes4);
}

/// @notice A minimal ERC-6551 token-bound account.
///
///         The account is bound to one ERC-721 token (chainId, tokenContract, tokenId).
///         Whoever owns that NFT controls the account: `owner()` resolves live from the
///         token contract, so transferring the NFT transfers control of everything the
///         account holds. That is the whole point of the primitive for `AevumNames`:
///         a handle and its wallet move together.
///
/// @dev Minimal-profile notes (deliberate, documented trade-offs):
///      - Accounts are self-contained contracts deployed by the registry via CREATE2.
///        The EIP-6551 `implementation` parameter is reserved and must be `address(0)`.
///      - Only operation 0 (Call) is supported; DelegateCall is refused.
///      - If the bound NFT is burned, `owner()` returns address(0) and the account is
///        locked forever (funds sent to it are unrecoverable). Handles should not be burned
///        while their account holds value.
///      - `isValidSignature` verifies an ECDSA signature by the current NFT owner, or
///        delegates to the owner contract's ERC-1271 if the owner is a contract.
contract ERC6551Account is IERC6551Account {
    bytes4 internal constant _MAGICVALUE = 0x1626ba7e;
    bytes4 internal constant _INVALID = 0xffffffff;

    uint256 public immutable chainId;
    address public immutable tokenContract;
    uint256 public immutable tokenId;
    uint256 public immutable salt;
    address public immutable implementation;

    error NotOwner(address caller, address owner);
    error UnsupportedOperation(uint8 operation);

    constructor(uint256 chainId_, address tokenContract_, uint256 tokenId_, uint256 salt_, address implementation_) {
        chainId = chainId_;
        tokenContract = tokenContract_;
        tokenId = tokenId_;
        salt = salt_;
        implementation = implementation_;
    }

    receive() external payable {}

    function token() external view returns (uint256 chainId_, address tokenContract_, uint256 tokenId_) {
        return (chainId, tokenContract, tokenId);
    }

    /// @notice Current owner of the bound NFT. address(0) if the token no longer exists.
    function owner() public view returns (address) {
        try IERC721(tokenContract).ownerOf(tokenId) returns (address currentOwner) {
            return currentOwner;
        } catch {
            return address(0);
        }
    }

    /// @notice Execute a call from the account. Only the current NFT owner may call.
    function execute(address to, uint256 value, bytes calldata data, uint8 operation)
        external
        payable
        returns (bytes memory result)
    {
        if (operation != 0) revert UnsupportedOperation(operation);
        address currentOwner = owner();
        if (currentOwner == address(0) || msg.sender != currentOwner) revert NotOwner(msg.sender, currentOwner);

        (bool success, bytes memory returndata) = to.call{value: value}(data);
        if (!success) {
            assembly {
                revert(add(returndata, 0x20), mload(returndata))
            }
        }
        result = returndata;
    }

    /// @notice ERC-1271: valid iff signed by the current NFT owner (EOA or contract).
    function isValidSignature(bytes32 hash, bytes memory signature) external view returns (bytes4) {
        address currentOwner = owner();
        if (currentOwner == address(0)) return _INVALID;

        if (signature.length == 65) {
            (address signer, ECDSA.RecoverError error,) = ECDSA.tryRecover(hash, signature);
            if (error == ECDSA.RecoverError.NoError && signer == currentOwner) return _MAGICVALUE;
            return _INVALID;
        }
        try IERC1271(currentOwner).isValidSignature(hash, signature) returns (bytes4 magic) {
            return magic == _MAGICVALUE ? _MAGICVALUE : _INVALID;
        } catch {
            return _INVALID;
        }
    }

    function supportsInterface(bytes4 interfaceId) external pure returns (bool) {
        return interfaceId == type(IERC6551Account).interfaceId || interfaceId == type(IERC165).interfaceId;
    }
}
