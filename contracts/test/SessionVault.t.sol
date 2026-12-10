// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SessionVault} from "../src/SessionVault.sol";
import {MockUSD8} from "../src/mocks/MockUSD8.sol";

contract SessionVaultTest is Test {
    MockUSD8 token;
    SessionVault vault;

    address owner = makeAddr("owner");
    address agent = makeAddr("agent");
    address coffee = makeAddr("coffee");
    address books = makeAddr("books");

    uint256 constant FUND = 100e6; // 100 tUSD8
    uint256 constant PER_PAYMENT = 5e6; // 5 tUSD8
    uint256 constant DAILY = 20e6; // 20 tUSD8
    uint256 constant TOTAL = 50e6; // 50 tUSD8
    uint256 constant WEEK = 7 days;

    uint256 sessionId;
    uint256 expiresAt;

    function setUp() public {
        vm.warp(1_700_000_000);
        token = new MockUSD8();
        vault = new SessionVault(IERC20(address(token)));
        token.mint(owner, FUND);

        vm.startPrank(owner);
        token.approve(address(vault), FUND);
        vault.deposit(FUND);
        expiresAt = block.timestamp + WEEK;
        sessionId = vault.createSession(agent, PER_PAYMENT, DAILY, TOTAL, expiresAt, false);
        vault.setRecipient(sessionId, coffee, true);
        vm.stopPrank();
    }

    // ---------- funding ----------

    function test_deposit_and_withdraw() public {
        assertEq(vault.balanceOf(owner), FUND);
        vm.prank(owner);
        vault.withdraw(40e6);
        assertEq(vault.balanceOf(owner), 60e6);
        assertEq(token.balanceOf(owner), 40e6);
    }

    function test_deposit_revertsOnZero() public {
        vm.prank(owner);
        vm.expectRevert(SessionVault.ZeroAmount.selector);
        vault.deposit(0);
    }

    function test_withdraw_moreThanBalance() public {
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(SessionVault.InsufficientVault.selector, FUND, FUND + 1));
        vault.withdraw(FUND + 1);
    }

    // ---------- session creation ----------

    function test_createSession_defaults() public view {
        SessionVault.Session memory s = vault.sessionOf(sessionId);
        assertEq(s.owner, owner);
        assertEq(s.agent, agent);
        assertEq(s.perPaymentCap, PER_PAYMENT);
        assertEq(s.dailyCap, DAILY);
        assertEq(s.totalCap, TOTAL);
        assertEq(s.expiresAt, expiresAt);
        assertTrue(s.active);
        assertFalse(s.paused);
        assertFalse(s.allowAnyRecipient);
    }

    function test_createSession_capsMustBeOrdered() public {
        vm.prank(owner);
        vm.expectRevert(SessionVault.BadCaps.selector);
        vault.createSession(agent, 10e6, 5e6, 20e6, expiresAt, true);
    }

    function test_createSession_totalCapCoveredByVault() public {
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(SessionVault.InsufficientVault.selector, FUND, FUND + 1));
        vault.createSession(agent, PER_PAYMENT, DAILY, FUND + 1, expiresAt, true);
    }

    function test_createSession_needsFutureExpiry() public {
        vm.prank(owner);
        vm.expectRevert(SessionVault.BadExpiry.selector);
        vault.createSession(agent, PER_PAYMENT, DAILY, TOTAL, block.timestamp, true);
    }

    // ---------- paying ----------

    function test_pay_movesFundsAndTracksSpend() public {
        vm.prank(agent);
        vault.pay(sessionId, coffee, 4e6, "flat white");

        assertEq(token.balanceOf(coffee), 4e6);
        assertEq(vault.balanceOf(owner), FUND - 4e6);
        SessionVault.Session memory s = vault.sessionOf(sessionId);
        assertEq(s.spentToday, 4e6);
        assertEq(s.spentTotal, 4e6);
        assertEq(vault.remainingToday(sessionId), DAILY - 4e6);
        assertEq(vault.remainingTotal(sessionId), TOTAL - 4e6);
    }

    function test_pay_emitsDrawn() public {
        vm.expectEmit(true, true, true, true, address(vault));
        emit SessionVault.Drawn(sessionId, agent, coffee, 4e6, "beans");
        vm.prank(agent);
        vault.pay(sessionId, coffee, 4e6, "beans");
    }

    function test_pay_onlyAgent() public {
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(SessionVault.NotAgent.selector, sessionId, owner));
        vault.pay(sessionId, coffee, 4e6, "");
    }

    function test_pay_overPerPayment() public {
        vm.prank(agent);
        vm.expectRevert(
            abi.encodeWithSelector(SessionVault.OverPerPayment.selector, PER_PAYMENT + 1, PER_PAYMENT)
        );
        vault.pay(sessionId, coffee, PER_PAYMENT + 1, "");
    }

    function test_pay_overDaily() public {
        vm.startPrank(agent);
        for (uint256 i = 0; i < 4; i++) {
            vault.pay(sessionId, coffee, PER_PAYMENT, "");
        }
        vm.expectRevert(abi.encodeWithSelector(SessionVault.OverDaily.selector, 1, 0));
        vault.pay(sessionId, coffee, 1, "");
        vm.stopPrank();
    }

    function test_pay_overTotal() public {
        // 5 per payment, 20 per day, so the 50 total is hit on day three.
        vm.startPrank(agent);
        for (uint256 day = 0; day < 2; day++) {
            for (uint256 i = 0; i < 4; i++) {
                vault.pay(sessionId, coffee, PER_PAYMENT, "");
            }
            vm.warp(block.timestamp + 1 days);
        }
        vault.pay(sessionId, coffee, PER_PAYMENT, "");
        vault.pay(sessionId, coffee, PER_PAYMENT, "");
        vm.expectRevert(abi.encodeWithSelector(SessionVault.OverTotal.selector, 1, 0));
        vault.pay(sessionId, coffee, 1, "");
        vm.stopPrank();
    }

    function test_pay_dailyCapResetsNextDay() public {
        vm.startPrank(agent);
        for (uint256 i = 0; i < 4; i++) {
            vault.pay(sessionId, coffee, PER_PAYMENT, "");
        }
        assertEq(vault.remainingToday(sessionId), 0);
        vm.warp(block.timestamp + 1 days);
        assertEq(vault.remainingToday(sessionId), DAILY);
        vault.pay(sessionId, coffee, PER_PAYMENT, "");
        vm.stopPrank();
    }

    function test_pay_allowlist() public {
        vm.prank(agent);
        vm.expectRevert(abi.encodeWithSelector(SessionVault.NotAllowed.selector, books));
        vault.pay(sessionId, books, 1e6, "");
    }

    function test_pay_allowAny() public {
        vm.prank(owner);
        vault.setAllowAnyRecipient(sessionId, true);
        vm.prank(agent);
        vault.pay(sessionId, books, 1e6, "");
        assertEq(token.balanceOf(books), 1e6);
    }

    function test_pay_expired() public {
        vm.warp(expiresAt);
        vm.prank(agent);
        vm.expectRevert(abi.encodeWithSelector(SessionVault.Expired.selector, sessionId));
        vault.pay(sessionId, coffee, 1e6, "");
    }

    function test_pay_paused() public {
        vm.prank(owner);
        vault.pauseSession(sessionId, true);
        vm.prank(agent);
        vm.expectRevert(abi.encodeWithSelector(SessionVault.Paused.selector, sessionId));
        vault.pay(sessionId, coffee, 1e6, "");
    }

    function test_pay_revoked() public {
        vm.prank(owner);
        vault.revokeSession(sessionId);
        vm.prank(agent);
        vm.expectRevert(abi.encodeWithSelector(SessionVault.Inactive.selector, sessionId));
        vault.pay(sessionId, coffee, 1e6, "");
    }

    function test_pay_insufficientVault() public {
        vm.prank(owner);
        vault.withdraw(FUND - 1e6);
        vm.prank(agent);
        vm.expectRevert(abi.encodeWithSelector(SessionVault.InsufficientVault.selector, 1e6, 2e6));
        vault.pay(sessionId, coffee, 2e6, "");
    }

    function test_pay_memoTooLong() public {
        string memory memo = new string(141);
        vm.prank(agent);
        vm.expectRevert(SessionVault.MemoTooLong.selector);
        vault.pay(sessionId, coffee, 1e6, memo);
    }

    // ---------- management ----------

    function test_updateSession_downCaps() public {
        vm.startPrank(agent);
        vault.pay(sessionId, coffee, 4e6, "");
        vm.stopPrank();

        vm.prank(owner);
        vault.updateSession(sessionId, 2e6, 6e6, 30e6, expiresAt);
        SessionVault.Session memory s = vault.sessionOf(sessionId);
        assertEq(s.perPaymentCap, 2e6);
        assertEq(s.dailyCap, 6e6);
        assertEq(s.totalCap, 30e6);
        assertEq(s.spentTotal, 4e6, "spend history kept");
    }

    function test_updateSession_cannotDropBelowSpent() public {
        vm.prank(agent);
        vault.pay(sessionId, coffee, 4e6, "");
        vm.prank(owner);
        vm.expectRevert(SessionVault.BadCaps.selector);
        vault.updateSession(sessionId, 2e6, 6e6, 3e6, expiresAt);
    }

    function test_onlyOwnerManages() public {
        vm.startPrank(agent);
        vm.expectRevert(abi.encodeWithSelector(SessionVault.NotOwner.selector, sessionId, agent));
        vault.updateSession(sessionId, 1, 1, 1, block.timestamp + 1);
        vm.expectRevert(abi.encodeWithSelector(SessionVault.NotOwner.selector, sessionId, agent));
        vault.revokeSession(sessionId);
        vm.expectRevert(abi.encodeWithSelector(SessionVault.NotOwner.selector, sessionId, agent));
        vault.setRecipient(sessionId, books, true);
        vm.stopPrank();
    }

    function test_revokeKeepsOwnerBalance() public {
        vm.prank(agent);
        vault.pay(sessionId, coffee, 4e6, "");
        vm.prank(owner);
        vault.revokeSession(sessionId);
        assertEq(vault.balanceOf(owner), FUND - 4e6);
        vm.prank(owner);
        vault.withdraw(FUND - 4e6);
        assertEq(token.balanceOf(owner), FUND - 4e6);
    }

    function test_unknownSession() public {
        vm.expectRevert(abi.encodeWithSelector(SessionVault.UnknownSession.selector, 99));
        vault.sessionOf(99);
    }

    // ---------- fuzz ----------

    function testFuzz_pay_withinCaps(uint256 amount) public {
        amount = bound(amount, 1, PER_PAYMENT);
        vm.prank(agent);
        vault.pay(sessionId, coffee, amount, "");
        assertEq(token.balanceOf(coffee), amount);
        assertEq(vault.balanceOf(owner), FUND - amount);
    }

    function testFuzz_pay_overPerPayment(uint256 amount) public {
        amount = bound(amount, PER_PAYMENT + 1, type(uint128).max);
        vm.prank(agent);
        vm.expectRevert(abi.encodeWithSelector(SessionVault.OverPerPayment.selector, amount, PER_PAYMENT));
        vault.pay(sessionId, coffee, amount, "");
    }
}
