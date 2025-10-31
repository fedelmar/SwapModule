# 📋 Resumen de Funciones - SwapModule

Guía completa de las funciones disponibles en el contrato SwapModule para Uniswap V2.

## 🎯 Funciones Principales

### 1. `swapExactInputSingle` - **Función Principal de Swap**

**¿Qué hace?**
Intercambia una cantidad exacta de tokens de entrada por la máxima cantidad posible de tokens de salida en Uniswap V2.

**Firma:**
```solidity
function swapExactInputSingle(
    address tokenIn,      // Dirección del token que envías
    address tokenOut,     // Dirección del token que quieres recibir
    uint256 amountIn,     // Cantidad exacta a intercambiar
    uint256 amountOutMin  // Cantidad mínima aceptada (protección de slippage)
) external returns (uint256 amountOut)
```

**Uso práctico:**
```solidity
// Ejemplo: Intercambiar 100 USDC por DAI
uint256 amountIn = 100 * 10**6;  // 100 USDC (6 decimales)
uint256 minAmountOut = 95 * 10**18;  // Aceptar mínimo 95 DAI (tolerancia 5%)

uint256 received = swapModule.swapExactInputSingle(
    0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48,  // USDC
    0x6B175474E89094C44Da98b954EedeAC495271d0F,  // DAI
    amountIn,
    minAmountOut
);
```

**Características:**
- ✅ Intercambia tokens ERC20 en Uniswap V2
- ✅ Protección contra slippage con `amountOutMin`
- ✅ Validaciones automáticas (direcciones, cantidades, existencia del par)
- ✅ Usa SafeERC20 para transferencias seguras
- ✅ Calcula el amountOut real basado en balances
- ✅ Emite evento `SwapModule_SwapExecuted` para trazabilidad

**Requisitos previos:**
1. El usuario debe aprobar tokens al contrato: `IERC20(tokenIn).approve(address(swapModule), amountIn)`
2. Debe existir un par en Uniswap V2 para esos tokens
3. Debe haber liquidez suficiente en el par

---

### 2. `getAmountOut` - **Calculadora de Precios**

**¿Qué hace?**
Calcula cuántos tokens recibirás de un swap usando la fórmula AMM de Uniswap V2 (x * y = k).

**Firma:**
```solidity
function getAmountOut(
    uint256 amountIn,    // Cantidad de entrada
    uint256 reserveIn,   // Reserva del token de entrada en el par
    uint256 reserveOut   // Reserva del token de salida en el par
) public pure returns (uint256 amountOut)
```

**Uso práctico:**
```solidity
// Calcular cuánto recibirías antes de hacer el swap
uint256 amountOut = swapModule.getAmountOut(
    100 * 10**18,        // 100 tokens de entrada
    1000 * 10**18,       // 1000 tokens en la reserva de entrada
    2000 * 10**18        // 2000 tokens en la reserva de salida
);

console.log("Recibirás:", amountOut);  // Ejemplo: ~181 tokens (con fee del 0.3%)
```

**Fórmula matemática:**
```
amountOut = (amountIn * 997 * reserveOut) / (reserveIn * 1000 + amountIn * 997)
```
- `997` = 1000 - 3 (fee del 0.3%)
- `1000` = denominador base

**Características:**
- ✅ Función `pure` (no lee estado, solo cálculos)
- ✅ Útil para estimar el resultado antes del swap
- ✅ Perfecta para mostrarlo en frontend/UIs
- ✅ Muestra explícitamente la fórmula AMM

**Casos de uso:**
- Mostrar precio estimado antes de confirmar swap
- Validar si un swap es rentable
- Calcular slippage tolerado

---

### 3. `getPair` - **Buscador de Pares**

**¿Qué hace?**
Consulta si existe un par de tokens en Uniswap V2 y devuelve su dirección.

**Firma:**
```solidity
function getPair(
    address tokenA,  // Primer token
    address tokenB    // Segundo token
) external view returns (address pair)
```

**Uso práctico:**
```solidity
// Verificar si existe par USDC/DAI
address pair = swapModule.getPair(
    0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48,  // USDC
    0x6B175474E89094C44Da98b954EedeAC495271d0F   // DAI
);

if (pair != address(0)) {
    console.log("✅ Par existe en:", pair);
} else {
    console.log("❌ Par no existe");
}
```

**Características:**
- ✅ Función `view` (solo lectura, sin gas)
- ✅ Retorna `address(0)` si el par no existe
- ✅ Útil para validar antes de intentar un swap

**Casos de uso:**
- Validar si puedes hacer swap entre dos tokens
- Listar pares disponibles en una UI
- Verificar liquidez antes de invertir

---

## 🔧 Modificadores (Validaciones Automáticas)

### `validTokenAddresses`
Valida que las direcciones no sean cero y sean diferentes.
- ✅ Previene errores comunes
- ✅ Se aplica automáticamente en `swapExactInputSingle`

### `validAmount`
Valida que la cantidad sea mayor que cero.
- ✅ Previene swaps vacíos
- ✅ Se aplica automáticamente en `swapExactInputSingle`

### `pairExists`
Valida que el par exista en Uniswap V2.
- ✅ Previene intentos de swap en pares inexistentes
- ✅ Se aplica automáticamente en `swapExactInputSingle`

---

## 💡 Ejemplos de Uso Completo

### Ejemplo 1: Swap Simple
```solidity
// 1. Aprobar tokens (una vez, o usar approve máximo)
IERC20(usdc).approve(address(swapModule), type(uint256).max);

// 2. Calcular precio estimado
uint256 amountIn = 100 * 10**6;  // 100 USDC
uint256 estimatedOut = swapModule.getAmountOut(...);  // Calcular con reservas

// 3. Hacer swap con 5% de slippage tolerado
uint256 minOut = estimatedOut * 95 / 100;  // 95% del estimado
uint256 received = swapModule.swapExactInputSingle(
    usdc,
    dai,
    amountIn,
    minOut
);
```

### Ejemplo 2: Flujo Completo con Validaciones
```solidity
// 1. Verificar que el par existe
address pair = swapModule.getPair(tokenA, tokenB);
require(pair != address(0), "Par no existe");

// 2. Obtener reservas del par
IUniswapV2Pair(pair).getReserves();

// 3. Calcular amountOut esperado
uint256 expectedOut = swapModule.getAmountOut(amountIn, reserveIn, reserveOut);

// 4. Establecer slippage (ej: 2%)
uint256 minOut = expectedOut * 98 / 100;

// 5. Ejecutar swap
uint256 actualOut = swapModule.swapExactInputSingle(
    tokenA,
    tokenB,
    amountIn,
    minOut
);
```

---

## 📊 Eventos Emitidos

### `SwapModule_SwapExecuted`
Se emite cada vez que se ejecuta un swap exitoso.

```solidity
event SwapModule_SwapExecuted(
    address indexed user,      // Usuario que ejecutó el swap
    address indexed tokenIn,   // Token de entrada
    address indexed tokenOut,  // Token de salida
    uint256 amountIn,          // Cantidad enviada
    uint256 amountOut          // Cantidad recibida
);
```

**Uso:**
- Monitorear swaps en tiempo real
- Audit trail de transacciones
- Analytics y estadísticas
- Notificaciones en frontend

---

## 🚨 Errores Posibles

El contrato puede revertir con estos errores:

1. **`SwapModule_InvalidAddress`**: Dirección cero o tokens iguales
2. **`SwapModule_InvalidAmount`**: Cantidad es cero
3. **`SwapModule_PairDoesNotExist`**: El par no existe en Uniswap V2
4. **`SwapModule_InsufficientOutputAmount`**: El amountOut es menor que `amountOutMin`
5. **`SwapModule_InsufficientLiquidity`**: Reservas insuficientes para el cálculo

---

## 🎓 Casos de Uso Educativos

Este contrato es perfecto para:

1. **Aprender AMMs**: Entender cómo funciona la fórmula x * y = k
2. **Swaps directos**: Ver cómo interactuar con Uniswap V2 sin router
3. **Seguridad**: Ver validaciones, SafeERC20, y manejo de errores
4. **Proyectos educativos**: Base para construir bots, dashboards, etc.

---

## ⚙️ Configuración Requerida

```solidity
// Constructor requiere la dirección del Factory de Uniswap V2
SwapModule swapModule = new SwapModule(factoryAddress);

// Sepolia: 0xF62c03E08ada871A0bEb309762E260a7a6a880E6
// Mainnet: 0x5C69bEe701ef814a2B6a3EDD4B1652CB9cc5aA6f
```

---

## 📝 Resumen Rápido

| Función | Tipo | Propósito |
|---------|------|-----------|
| `swapExactInputSingle` | `external` | Intercambiar tokens |
| `getAmountOut` | `public pure` | Calcular precio |
| `getPair` | `external view` | Buscar par |

**Flujo típico:**
1. Verificar par con `getPair()`
2. Calcular precio con `getAmountOut()`
3. Ejecutar swap con `swapExactInputSingle()`
4. Escuchar evento `SwapModule_SwapExecuted`
