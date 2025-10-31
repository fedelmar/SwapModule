# 📋 Comandos Rápidos de Cast para SwapModule

## ⚡ Setup Rápido

```bash
# Configurar variables
source .env
export SWAP_MODULE="0xTU_DIRECCION"  # Reemplaza con tu dirección
export RPC_URL="$TENDERLY_RPC_URL"
export WALLET="wallet"
export USER_ADDRESS=$(cast wallet address $WALLET)

# Tokens
export WETH="0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2"
export USDC="0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48"
```

## 🔍 Verificaciones Básicas

```bash
# Verificar Factory
cast call $SWAP_MODULE "FACTORY()(address)" --rpc-url $RPC_URL

# Obtener par WETH/USDC
cast call $SWAP_MODULE "getPair(address,address)(address)" $WETH $USDC --rpc-url $RPC_URL

# Verificar balance de WETH
cast call $WETH "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $RPC_URL

# Verificar aprobación
cast call $WETH "allowance(address,address)(uint256)" $USER_ADDRESS $SWAP_MODULE --rpc-url $RPC_URL
```

## 💰 Aprobar Tokens

```bash
# Aprobar WETH
cast send $WETH "approve(address,uint256)" \
  $SWAP_MODULE 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff \
  --rpc-url $RPC_URL \
  --account $WALLET

# Aprobar USDC
cast send $USDC "approve(address,uint256)" \
  $SWAP_MODULE 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff \
  --rpc-url $RPC_URL \
  --account $WALLET
```

## 🧮 Calcular AmountOut

```bash
# Calcular amountOut para 1 WETH
cast call $SWAP_MODULE "getAmountOut(uint256,uint256,uint256)(uint256)" \
  1000000000000000000 \  # 1 WETH
  RESERVE_IN \            # Reserva del token de entrada
  RESERVE_OUT \           # Reserva del token de salida
  --rpc-url $RPC_URL
```

## 🔄 Ejecutar Swap

```bash
# Swap: 1 WETH → USDC
cast send $SWAP_MODULE "swapExactInputSingle(address,address,uint256,uint256)" \
  $WETH \
  $USDC \
  1000000000000000000 \  # 1 WETH
  2000000000 \            # Mínimo 2000 USDC (ajustar según mercado)
  --rpc-url $RPC_URL \
  --account $WALLET

# Swap: 1000 USDC → WETH
cast send $SWAP_MODULE "swapExactInputSingle(address,address,uint256,uint256)" \
  $USDC \
  $WETH \
  1000000000 \            # 1000 USDC
  500000000000000000 \    # Mínimo 0.5 WETH
  --rpc-url $RPC_URL \
  --account $WALLET
```

## ✅ Verificar Resultados

```bash
# Ver balance después del swap
cast call $WETH "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $RPC_URL
cast call $USDC "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $RPC_URL

# Ver logs de eventos (reemplaza TX_HASH)
cast receipt TX_HASH --rpc-url $RPC_URL
```

## 🎯 Script Automatizado

Para usar el script completo con todas las pruebas:

```bash
# Opción 1: Usar el script bash
export SWAP_MODULE="0xTU_DIRECCION"
./test_swapmodule.sh

# Opción 2: Ver documentación completa
cat TEST_CAST_COMMANDS.md
```

## 📊 Conversión de Unidades

```bash
# Convertir a human-readable
cast --to-unit 1000000000000000000 ether    # WETH
cast --to-unit 1000000000 6                # USDC

# Convertir desde human-readable
cast --to-wei 1 ether                      # 1 ETH en wei
cast --to-wei 1000 6                       # 1000 USDC
```

