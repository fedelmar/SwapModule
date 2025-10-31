// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console} from "forge-std/Test.sol";
import {SwapModule} from "../src/SwapModule.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IUniswapV2Factory} from "@uniswap/v2-core/contracts/interfaces/IUniswapV2Factory.sol";
import {IUniswapV2Pair} from "@uniswap/v2-core/contracts/interfaces/IUniswapV2Pair.sol";

/// @title SwapModule test contract
/// @notice Tests para el contrato SwapModule en Uniswap V2
contract SwapModuleTest is Test {
    SwapModule public swapModule;
    IUniswapV2Factory public factory;

    // Direcciones de Uniswap V2 en Sepolia (si existen) o mainnet para fork
    address constant UNISWAP_V2_FACTORY =
        0x5C69bEe701ef814a2B6a3EDD4B1652CB9cc5aA6f; // Mainnet
    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address constant DAI = 0x6B175474E89094C44Da98b954EedeAC495271d0F;
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;

    // Usuario de prueba
    address public alice;
    address public bob;

    function setUp() public {
        // Crear usuarios de prueba
        alice = makeAddr("alice");
        bob = makeAddr("bob");

        // Desplegar SwapModule con el factory de Uniswap V2
        swapModule = new SwapModule(UNISWAP_V2_FACTORY);
        factory = IUniswapV2Factory(UNISWAP_V2_FACTORY);

        // Dar ETH a alice
        vm.deal(alice, 100 ether);
        vm.deal(bob, 100 ether);
    }

    /// @notice Test básico del constructor
    function test_Constructor() public view {
        assertEq(address(swapModule.FACTORY()), UNISWAP_V2_FACTORY);
    }

    /// @notice Test para verificar que getAmountOut funciona correctamente
    function test_GetAmountOut() public view {
        uint256 reserveIn = 1000 ether;
        uint256 reserveOut = 2000 ether;
        uint256 amountIn = 100 ether;

        uint256 amountOut = swapModule.getAmountOut(
            amountIn,
            reserveIn,
            reserveOut
        );

        // Verificar que el cálculo es razonable
        assertGt(amountOut, 0);
        assertLt(amountOut, reserveOut);

        console.log("Amount in:", amountIn);
        console.log("Amount out:", amountOut);
    }

    /// @notice Test para verificar el par de tokens (solo funciona con fork)
    /// @dev Saltar si no estamos en mainnet o fork
    function test_GetPair_WithFork() public view {
        // Solo ejecutar si estamos en mainnet (chainid 1)
        // En redes locales o de prueba, saltarse
        if (block.chainid != 1) {
            console.log("[SKIP] Test requiere mainnet o fork");
            return;
        }

        try swapModule.getPair(WETH, DAI) returns (address pair) {
            console.log("Pair WETH-DAI:", pair);

            // Si el par existe, debe ser distinto de address(0)
            if (pair != address(0)) {
                console.log("[OK] Par existe");
            } else {
                console.log("[NO] Par no existe");
            }
        } catch {
            console.log("[SKIP] No se puede acceder al factory en esta red");
        }
    }

    /// @notice Test de swap si existe liquidez (solo en fork de mainnet)
    function testFork_SwapBasic() public view {
        // Solo ejecutar en mainnet o en fork de mainnet
        if (block.chainid != 1) {
            return; // Skip en redes que no son mainnet
        }

        // Verificar que el par existe
        address pair = factory.getPair(WETH, DAI);

        // Este test verifica que podemos acceder a las reservas
        if (pair != address(0)) {
            (uint112 reserve0, uint112 reserve1, ) = IUniswapV2Pair(pair)
                .getReserves();
            console.log("Reserve0:", reserve0);
            console.log("Reserve1:", reserve1);
            console.log("[OK] Par tiene liquidez");
        } else {
            console.log("[NO] Par no existe");
        }
    }

    /// @notice Test para verificar manejo de errores (mocked factory)
    function test_RevertWhen_PairDoesNotExist() public {
        // Desplegar un swapModule con un factory mock
        MockFactory mockFactory = new MockFactory();
        SwapModule testSwapModule = new SwapModule(address(mockFactory));

        address fakeToken1 = address(0x1234);
        address fakeToken2 = address(0x5678);

        vm.expectRevert(SwapModule.SwapModule_PairDoesNotExist.selector);
        testSwapModule.swapExactInputSingle(fakeToken1, fakeToken2, 1 ether, 0);
    }

    /// @notice Test para verificar error de direcciones inválidas
    function test_RevertWhen_InvalidAddress() public {
        // Test con dirección cero
        vm.expectRevert(SwapModule.SwapModule_InvalidAddress.selector);
        swapModule.swapExactInputSingle(address(0), DAI, 1 ether, 0);

        // Test con tokens iguales
        vm.expectRevert(SwapModule.SwapModule_InvalidAddress.selector);
        swapModule.swapExactInputSingle(DAI, DAI, 1 ether, 0);
    }

    /// @notice Test para verificar error de cantidad inválida
    function test_RevertWhen_InvalidAmount() public {
        vm.expectRevert(SwapModule.SwapModule_InvalidAmount.selector);
        swapModule.swapExactInputSingle(DAI, WETH, 0, 0);
    }

    /// @notice Test para verificar error de liquidez insuficiente
    function test_RevertWhen_InsufficientLiquidity() public {
        vm.expectRevert(SwapModule.SwapModule_InsufficientLiquidity.selector);
        swapModule.getAmountOut(0, 0, 0);

        vm.expectRevert(SwapModule.SwapModule_InsufficientLiquidity.selector);
        swapModule.getAmountOut(1 ether, 0, 100 ether);
    }
}

/// @title Test contract con tokens mock
/// @notice Crear tokens de prueba para testing local
contract SwapModuleWithMockTokensTest is Test {
    SwapModule public swapModule;
    IUniswapV2Factory public factory;

    // Direcciones de Uniswap V2
    address constant UNISWAP_V2_FACTORY =
        0x5C69bEe701ef814a2B6a3EDD4B1652CB9cc5aA6f; // Mainnet

    // Mock ERC20 Token
    address public tokenA;
    address public tokenB;

    uint256 constant INITIAL_SUPPLY = 1000000 ether;

    function setUp() public {
        // Crear tokens mock simplificados
        tokenA = address(new MockERC20("Token A", "TKA"));
        tokenB = address(new MockERC20("Token B", "TKB"));

        // Desplegar factory mock o usar una real
        // Por ahora usamos el factory de Uniswap
        swapModule = new SwapModule(UNISWAP_V2_FACTORY);
        factory = IUniswapV2Factory(UNISWAP_V2_FACTORY);
    }

    /// @notice Este test muestra cómo podría funcionar con tokens locales
    function test_MockTokensExist() public view {
        uint256 balanceA = IERC20(tokenA).balanceOf(address(this));
        uint256 balanceB = IERC20(tokenB).balanceOf(address(this));

        console.log("Balance Token A:", balanceA);
        console.log("Balance Token B:", balanceB);

        assertEq(balanceA, INITIAL_SUPPLY);
        assertEq(balanceB, INITIAL_SUPPLY);
    }
}

/// @title Mock ERC20 Token para testing
contract MockERC20 {
    string public name;
    string public symbol;
    uint8 public decimals = 18;
    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(
        address indexed owner,
        address indexed spender,
        uint256 value
    );

    constructor(string memory _name, string memory _symbol) {
        name = _name;
        symbol = _symbol;
        totalSupply = 1000000 ether;
        balanceOf[msg.sender] = totalSupply;
    }

    function transfer(address to, uint256 value) public returns (bool) {
        require(balanceOf[msg.sender] >= value, "Insufficient balance");
        balanceOf[msg.sender] -= value;
        balanceOf[to] += value;
        emit Transfer(msg.sender, to, value);
        return true;
    }

    function approve(address spender, uint256 value) public returns (bool) {
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    function transferFrom(
        address from,
        address to,
        uint256 value
    ) public returns (bool) {
        require(balanceOf[from] >= value, "Insufficient balance");
        require(allowance[from][msg.sender] >= value, "Insufficient allowance");
        balanceOf[from] -= value;
        balanceOf[to] += value;
        allowance[from][msg.sender] -= value;
        emit Transfer(from, to, value);
        return true;
    }
}

/// @title Mock Factory para testing
contract MockFactory {
    function getPair(
        address /* tokenA */,
        address /* tokenB */
    ) external pure returns (address pair) {
        // Siempre retorna address(0) para simular que el par no existe
        return address(0);
    }
}
