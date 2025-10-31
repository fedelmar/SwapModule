# Prueba Simple de Swap con Cast

Este documento te guía para hacer una prueba rápida de swap. Todo lo demás está en la sección de referencia adicional.

## 🚀 Prueba Rápida de Swap

### 1. Configurar variables

```bash
# Cargar variables del .env
source .env

# Configurar variables básicas (REEMPLAZA CON TUS VALORES)
export SWAP_MODULE=0xf6959fa5fe700bec06b85878a80f328b5708fabd  # Tu dirección desplegada
export USDC="0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48"
export DAI="0x6B175474E89094C44Da98b954EedeAC495271d0F"
export WALLET="wallet"
export USER_ADDRESS=0xfedea34480fa23762e3caca7742e23dc8969c6e5

# Verificar que están configuradas
echo "SWAP_MODULE: $SWAP_MODULE"
echo "TENDERLY_RPC_URL: $TENDERLY_RPC_URL"
```

### 2. Verificar balance de USDC

```bash
cast call $USDC "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $TENDERLY_RPC_URL
```

### 3. Aprobar USDC para el SwapModule

```bash
cast send $USDC "approve(address,uint256)" \
  $SWAP_MODULE 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff \
  --rpc-url $TENDERLY_RPC_URL \
  --account $WALLET \
  --json
```

### 4. Obtener par y calcular amountOut

```bash
# Obtener dirección del par USDC/DAI
export PAIR_USDC_DAI=$(cast call $SWAP_MODULE "getPair(address,address)(address)" $USDC $DAI --rpc-url $TENDERLY_RPC_URL)

# Obtener reservas (extraer solo los valores numéricos sin notación científica)
# cast call devuelve múltiples líneas, cada una con formato: "valor [notación_científica]"
export RESERVES=$(cast call $PAIR_USDC_DAI "getReserves()(uint112,uint112,uint32)" --rpc-url $TENDERLY_RPC_URL)
export RESERVE0=$(echo $RESERVES | awk '{print $1}')
export RESERVE1=$(echo $RESERVES | awk '{print $2}')

# Verificar que las reservas no sean cero
if [ -z "$RESERVE0" ] || [ -z "$RESERVE1" ] || [ "$RESERVE0" = "0" ] || [ "$RESERVE1" = "0" ]; then
    echo "⚠️ Error: El par no tiene liquidez suficiente"
    echo "RESERVE0: $RESERVE0"
    echo "RESERVE1: $RESERVE1"
    exit 1
fi

echo "Reservas extraídas correctamente:"
echo "RESERVE0: $RESERVE0"
echo "RESERVE1: $RESERVE1"


# Verificar cuál token es token0
export TOKEN0=$(cast call $PAIR_USDC_DAI "token0()(address)" --rpc-url $TENDERLY_RPC_URL)
export TOKEN1=$(cast call $PAIR_USDC_DAI "token1()(address)" --rpc-url $TENDERLY_RPC_URL)

# Determinar qué reserva corresponde a cada token
if [ "$TOKEN0" = "$USDC" ]; then
    export RESERVE_IN=$RESERVE0
    export RESERVE_OUT=$RESERVE1
else
    export RESERVE_IN=$RESERVE1
    export RESERVE_OUT=$RESERVE0
fi

export AMOUNT_IN="10000000"  # 10 USDC (6 decimales)

# Calcular amountOut esperado usando getAmountOut del contrato
# Extraer solo el primer campo numérico (antes de notación científica)
export AMOUNT_OUT_RAW=$(cast call $SWAP_MODULE "getAmountOut(uint256,uint256,uint256)(uint256)" \
  $AMOUNT_IN \
  $RESERVE_IN \
  $RESERVE_OUT \
  --rpc-url $TENDERLY_RPC_URL 2>/dev/null | head -n1 | awk '{print $1}')

# Convertir a hex si no está ya en hex
if [[ $AMOUNT_OUT_RAW == 0x* ]]; then
    export AMOUNT_OUT_HEX=$AMOUNT_OUT_RAW
else
    export AMOUNT_OUT_HEX=$(cast --to-hex $AMOUNT_OUT_RAW)
fi

# Verificar que se obtuvo un resultado válido
if [ -z "$AMOUNT_OUT_HEX" ] || [ "$AMOUNT_OUT_HEX" = "0x" ] || [ "$AMOUNT_OUT_HEX" = "0x0" ]; then
    echo "⚠️ Error: No se pudo calcular amountOut. Verifica las reservas."
    echo "RESERVE_IN: $RESERVE_IN"
    echo "RESERVE_OUT: $RESERVE_OUT"
    exit 1
fi

# Convertir a decimal para verificación
export AMOUNT_OUT=$(cast --to-dec $AMOUNT_OUT_HEX)

echo "AmountOut esperado: $(cast --to-unit $AMOUNT_OUT ether) DAI"
echo "AmountOut (hex): $AMOUNT_OUT_HEX"
echo "AmountOut (dec): $AMOUNT_OUT"
```

### 5. Ejecutar swap

```bash
# Configurar amountOutMin (95% del amountOut esperado)
# Usar bc para cálculo preciso de enteros grandes
export AMOUNT_OUT_MIN=$(echo "scale=0; $AMOUNT_OUT * 95 / 100" | bc)

# Verificar que AMOUNT_OUT_MIN se calculó correctamente
if [ -z "$AMOUNT_OUT_MIN" ] || [ "$AMOUNT_OUT_MIN" = "0" ]; then
    echo "⚠️ Error: No se pudo calcular AMOUNT_OUT_MIN"
    exit 1
fi

echo "AmountOutMin (95%): $(cast --to-unit $AMOUNT_OUT_MIN ether) DAI"
echo "AmountOutMin (hex): $(cast --to-hex $AMOUNT_OUT_MIN)"

# Opcional: Simular primero para verificar
echo ""
echo "Simulando swap antes de ejecutar..."
export SIMULATED_OUT=$(cast call $SWAP_MODULE "swapExactInputSingle(address,address,uint256,uint256)(uint256)" \
  $USDC \
  $DAI \
  $AMOUNT_IN \
  $AMOUNT_OUT_MIN \
  --from $USER_ADDRESS \
  --rpc-url $TENDERLY_RPC_URL 2>/dev/null | head -n1 | xargs)

if [ -n "$SIMULATED_OUT" ] && [ "$SIMULATED_OUT" != "0x" ] && [ "$SIMULATED_OUT" != "0x0" ]; then
    export SIMULATED_OUT_DEC=$(cast --to-dec $SIMULATED_OUT)
    echo "✅ Simulación exitosa: $(cast --to-unit $SIMULATED_OUT_DEC ether) DAI"
else
    echo "⚠️ Advertencia: La simulación falló, pero continuando..."
fi

echo ""
echo "Ejecutando swap..."
# Ejecutar el swap
cast send $SWAP_MODULE "swapExactInputSingle(address,address,uint256,uint256)" \
  $USDC \
  $DAI \
  $AMOUNT_IN \
  $AMOUNT_OUT_MIN \
  --rpc-url $TENDERLY_RPC_URL \
  --account $WALLET \
  --json
```

### 6. Verificar resultado

```bash
# Ver balances después del swap
echo "USDC: $(cast --to-unit $(cast call $USDC "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $TENDERLY_RPC_URL) 6) USDC"
echo "DAI: $(cast --to-unit $(cast call $DAI "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $TENDERLY_RPC_URL) ether) DAI"
```

---

## 📚 Referencias Adicionales

### Verificación del Contrato

#### Verificar que el contrato existe
```bash
cast code $SWAP_MODULE --rpc-url $TENDERLY_RPC_URL
```

#### Verificar la dirección del Factory
```bash
cast call $SWAP_MODULE "FACTORY()(address)" --rpc-url $TENDERLY_RPC_URL
```

#### Verificar un par existente
```bash
cast call $SWAP_MODULE "getPair(address,address)(address)" $USDC $DAI --rpc-url $TENDERLY_RPC_URL
```

#### Verificar reservas del par
```bash
cast call $PAIR_USDC_DAI "getReserves()(uint112,uint112,uint32)" --rpc-url $TENDERLY_RPC_URL
cast call $PAIR_USDC_DAI "token0()(address)" --rpc-url $TENDERLY_RPC_URL
cast call $PAIR_USDC_DAI "token1()(address)" --rpc-url $TENDERLY_RPC_URL
```

### Verificación de Balances y Aprobaciones

#### Verificar balance de tokens
```bash
cast call $USDC "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $TENDERLY_RPC_URL
cast call $DAI "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $TENDERLY_RPC_URL
cast balance $USER_ADDRESS --rpc-url $TENDERLY_RPC_URL
```

#### Verificar aprobación actual
```bash
cast call $USDC "allowance(address,address)(uint256)" $USER_ADDRESS $SWAP_MODULE --rpc-url $TENDERLY_RPC_URL
cast call $DAI "allowance(address,address)(uint256)" $USER_ADDRESS $SWAP_MODULE --rpc-url $TENDERLY_RPC_URL
```

#### Aprobar tokens
```bash
cast send $USDC "approve(address,uint256)" \
  $SWAP_MODULE 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff \
  --rpc-url $TENDERLY_RPC_URL \
  --account $WALLET \
  --json

cast send $DAI "approve(address,uint256)" \
  $SWAP_MODULE 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff \
  --rpc-url $TENDERLY_RPC_URL \
  --account $WALLET \
  --json
```

### Simular swap (sin ejecutar)

```bash
export AMOUNT_IN="10000000"  # 10 USDC (6 decimales)
export AMOUNT_OUT_MIN="0"

cast call $SWAP_MODULE "swapExactInputSingle(address,address,uint256,uint256)(uint256)" \
  $USDC \
  $DAI \
  $AMOUNT_IN \
  $AMOUNT_OUT_MIN \
  --from $USER_ADDRESS \
  --rpc-url $TENDERLY_RPC_URL
```

### Swap: DAI → USDC (inverso)

```bash
export AMOUNT_IN="10000000000000000000"  # 10 DAI (18 decimales)
export AMOUNT_OUT_MIN="9500000"  # Mínimo 9.5 USDC (6 decimales)

cast send $SWAP_MODULE "swapExactInputSingle(address,address,uint256,uint256)" \
  $DAI \
  $USDC \
  $AMOUNT_IN \
  $AMOUNT_OUT_MIN \
  --rpc-url $TENDERLY_RPC_URL \
  --account $WALLET \
  --json
```

### Verificar eventos emitidos

```bash
# Reemplaza TX_HASH con el hash de tu transacción
export TX_HASH="0xTU_HASH_AQUI"

# Ver logs de la transacción
cast receipt $TX_HASH --rpc-url $TENDERLY_RPC_URL

# Ver logs del evento SwapModule_SwapExecuted
cast logs --from-block 0 --to-block latest \
  --address $SWAP_MODULE \
  --event "SwapModule_SwapExecuted(address,address,address,uint256,uint256)" \
  --rpc-url $TENDERLY_RPC_URL
```

### Pruebas de Errores

#### Intentar swap con par inexistente
```bash
cast send $SWAP_MODULE "swapExactInputSingle(address,address,uint256,uint256)" \
  $USDC \
  0x0000000000000000000000000000000000000001 \
  10000000 \
  0 \
  --rpc-url $TENDERLY_RPC_URL \
  --account $WALLET \
  --json
# Esperado: SwapModule_PairDoesNotExist()
```

#### Intentar swap con amountIn = 0
```bash
cast send $SWAP_MODULE "swapExactInputSingle(address,address,uint256,uint256)" \
  $USDC \
  $DAI \
  0 \
  0 \
  --rpc-url $TENDERLY_RPC_URL \
  --account $WALLET \
  --json
# Esperado: SwapModule_InvalidAmount()
```

#### Intentar swap con amountOutMin muy alto
```bash
cast send $SWAP_MODULE "swapExactInputSingle(address,address,uint256,uint256)" \
  $USDC \
  $DAI \
  10000000 \
  1000000000000000000000000000000 \
  --rpc-url $TENDERLY_RPC_URL \
  --account $WALLET \
  --json
# Esperado: SwapModule_InsufficientOutputAmount()
```

### Script Completo Automatizado

```bash
#!/bin/bash

set -e
source .env

# Configuración
export SWAP_MODULE="0xf6959fa5fe700bec06b85878a80f328b5708fabd"  # REEMPLAZA ESTO
export RPC_URL="$TENDERLY_RPC_URL"
export WALLET="wallet"
export USER_ADDRESS=0xfedea34480fa23762e3caca7742e23dc8969c6e5
export USDC="0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48"
export DAI="0x6B175474E89094C44Da98b954EedeAC495271d0F"

echo "🚀 Iniciando pruebas de SwapModule..."
echo "========================================"

# Verificar par
PAIR=$(cast call $SWAP_MODULE "getPair(address,address)(address)" $USDC $DAI --rpc-url $RPC_URL)
echo "Par: $PAIR"

# Verificar balances
USDC_BALANCE=$(cast call $USDC "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $RPC_URL)
DAI_BALANCE=$(cast call $DAI "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $RPC_URL)
echo "USDC: $(cast --to-unit $USDC_BALANCE 6) USDC"
echo "DAI: $(cast --to-unit $DAI_BALANCE ether) DAI"

# Aprobar si es necesario
USDC_ALLOWANCE=$(cast call $USDC "allowance(address,address)(uint256)" $USER_ADDRESS $SWAP_MODULE --rpc-url $RPC_URL)
if [ "$USDC_ALLOWANCE" = "0x0" ]; then
    echo "Aprobando USDC..."
    cast send $USDC "approve(address,uint256)" \
      $SWAP_MODULE 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff \
      --rpc-url $RPC_URL \
      --account $WALLET \
      --json > /dev/null
fi

# Calcular amountOut
AMOUNT_IN="10000000"  # 10 USDC
RESERVES=$(cast call $PAIR "getReserves()(uint112,uint112,uint32)" --rpc-url $RPC_URL)
TOKEN0=$(cast call $PAIR "token0()(address)" --rpc-url $RPC_URL)

# Extraer reservas correctamente (sin notación científica)
# cast call devuelve múltiples líneas, cada una con formato: "valor [notación_científica]"
RESERVE0=$(echo "$RESERVES" | sed -n '1p' | awk '{print $1}')
RESERVE1=$(echo "$RESERVES" | sed -n '2p' | awk '{print $1}')

# Verificar que las reservas no sean cero
if [ "$RESERVE0" = "0" ] || [ "$RESERVE1" = "0" ]; then
    echo "⚠️ Error: El par no tiene liquidez suficiente"
    exit 1
fi

# Determinar qué reserva corresponde a cada token
if [ "$TOKEN0" = "$USDC" ]; then
    RESERVE_IN=$RESERVE0
    RESERVE_OUT=$RESERVE1
else
    RESERVE_IN=$RESERVE1
    RESERVE_OUT=$RESERVE0
fi

# Calcular amountOut usando el contrato
# Extraer solo el primer campo numérico (antes de notación científica)
AMOUNT_OUT_RAW=$(cast call $SWAP_MODULE "getAmountOut(uint256,uint256,uint256)(uint256)" \
  $AMOUNT_IN $RESERVE_IN $RESERVE_OUT \
  --rpc-url $RPC_URL 2>/dev/null | head -n1 | awk '{print $1}')

# Convertir a hex si no está ya en hex
if [[ $AMOUNT_OUT_RAW == 0x* ]]; then
    AMOUNT_OUT_HEX=$AMOUNT_OUT_RAW
else
    AMOUNT_OUT_HEX=$(cast --to-hex $AMOUNT_OUT_RAW)
fi

# Verificar que se obtuvo un resultado válido
if [ -z "$AMOUNT_OUT_HEX" ] || [ "$AMOUNT_OUT_HEX" = "0x" ] || [ "$AMOUNT_OUT_HEX" = "0x0" ]; then
    echo "⚠️ Error: No se pudo calcular amountOut"
    exit 1
fi

AMOUNT_OUT=$(cast --to-dec $AMOUNT_OUT_HEX)
echo "AmountOut esperado: $(cast --to-unit $AMOUNT_OUT ether) DAI"

# Ejecutar swap
AMOUNT_OUT_MIN=$(echo "scale=0; $AMOUNT_OUT * 95 / 100" | bc)

# Verificar que AMOUNT_OUT_MIN se calculó correctamente
if [ -z "$AMOUNT_OUT_MIN" ] || [ "$AMOUNT_OUT_MIN" = "0" ]; then
    echo "⚠️ Error: No se pudo calcular AMOUNT_OUT_MIN"
    exit 1
fi

echo "AmountOutMin (95%): $(cast --to-unit $AMOUNT_OUT_MIN ether) DAI"
echo "Ejecutando swap..."
TX=$(cast send $SWAP_MODULE "swapExactInputSingle(address,address,uint256,uint256)" \
  $USDC $DAI $AMOUNT_IN $AMOUNT_OUT_MIN \
  --rpc-url $RPC_URL \
  --account $WALLET \
  --json | jq -r '.transactionHash')

echo "✅ Swap ejecutado! TX: $TX"

# Verificar balances después
sleep 2
NEW_USDC_BALANCE=$(cast call $USDC "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $RPC_URL)
NEW_DAI_BALANCE=$(cast call $DAI "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $RPC_URL)
echo "Nuevo USDC: $(cast --to-unit $NEW_USDC_BALANCE 6) USDC"
echo "Nuevo DAI: $(cast --to-unit $NEW_DAI_BALANCE ether) DAI"
```

### Conversión de Unidades

```bash
# Convertir a ether (18 decimales)
cast --to-unit 1000000000000000000 ether

# Convertir a USDC (6 decimales)
cast --to-unit 1000000000 6

# Convertir desde human-readable
cast --to-wei 1 ether  # 1 DAI o 1 WETH
cast --to-wei 10 6     # 10 USDC
cast --to-wei 10 ether # 10 DAI
```

### Debugging

```bash
# Ver todas las llamadas de una transacción
cast run $TX_HASH --rpc-url $RPC_URL

# Ver traces detallados
cast run $TX_HASH --rpc-url $RPC_URL -vvvv

# Ver estado del contrato
cast storage $SWAP_MODULE 0 --rpc-url $RPC_URL
```

### Notas Importantes

1. **Reemplaza `$SWAP_MODULE`** con la dirección real de tu contrato desplegado
2. **Asegúrate de tener fondos** en la wallet para gas y tokens
3. **Verifica que los pares existan** antes de hacer swaps
4. **Usa `amountOutMin` razonable** (90-95% del amountOut esperado)
5. **Los tokens tienen diferentes decimales**: 
   - **USDC**: 6 decimales (10 USDC = 10000000)
   - **DAI**: 18 decimales (10 DAI = 10000000000000000000)
