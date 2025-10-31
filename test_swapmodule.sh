#!/bin/bash

# ============================================
# Script de Pruebas para SwapModule con Cast
# ============================================

set -e

# Colores para output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Cargar variables del .env
if [ -f .env ]; then
    source .env
else
    echo -e "${RED}Error: Archivo .env no encontrado${NC}"
    exit 1
fi

# Configuración
if [ -z "$SWAP_MODULE" ]; then
    echo -e "${YELLOW}⚠️  Variable SWAP_MODULE no configurada${NC}"
    read -p "Ingresa la dirección del SwapModule desplegado: " SWAP_MODULE
    export SWAP_MODULE
fi

export RPC_URL="${TENDERLY_RPC_URL:-$RPC_URL}"
export WALLET="${WALLET:-wallet}"
export USER_ADDRESS=$(cast wallet address $WALLET 2>/dev/null || echo "")

if [ -z "$USER_ADDRESS" ]; then
    echo -e "${RED}Error: No se pudo obtener la dirección de la wallet '$WALLET'${NC}"
    exit 1
fi

# Tokens comunes en Mainnet
export WETH="0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2"
export USDC="0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48"
export DAI="0x6B175474E89094C44Da98b954EedeAC495271d0F"
export USDT="0xdAC17F958D2ee523a2206206994597C13D831ec7"

echo -e "${BLUE}🚀 Iniciando pruebas de SwapModule...${NC}"
echo "========================================"
echo -e "SwapModule: ${GREEN}$SWAP_MODULE${NC}"
echo -e "User: ${GREEN}$USER_ADDRESS${NC}"
echo -e "RPC: ${BLUE}$RPC_URL${NC}"
echo ""

# Función helper para mostrar balances
show_balance() {
    local token=$1
    local decimals=${2:-18}
    local balance=$(cast call $token "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url $RPC_URL 2>/dev/null || echo "0")
    local token_name=$3
    if [ "$balance" != "0" ] && [ -n "$balance" ]; then
        echo -e "   ${GREEN}$token_name balance: $(cast --to-unit $balance $decimals)${NC}"
    else
        echo -e "   ${YELLOW}$token_name balance: 0${NC}"
    fi
}

# 1. Verificar Factory
echo -e "${BLUE}1️⃣  Verificando Factory...${NC}"
FACTORY=$(cast call $SWAP_MODULE "FACTORY()(address)" --rpc-url $RPC_URL)
echo -e "   Factory: ${GREEN}$FACTORY${NC}"
EXPECTED_FACTORY="0x5C69bEe701ef814a2B6a3EDD4B1652CB9cc5aA6f"
if [ "$FACTORY" = "$EXPECTED_FACTORY" ]; then
    echo -e "   ${GREEN}✅ Factory correcto${NC}"
else
    echo -e "   ${YELLOW}⚠️  Factory diferente al esperado${NC}"
fi
echo ""

# 2. Verificar par WETH/USDC
echo -e "${BLUE}2️⃣  Verificando par WETH/USDC...${NC}"
PAIR=$(cast call $SWAP_MODULE "getPair(address,address)(address)" $WETH $USDC --rpc-url $RPC_URL)
if [ "$PAIR" = "0x0000000000000000000000000000000000000000" ]; then
    echo -e "   ${RED}❌ Par WETH/USDC no existe${NC}"
    echo -e "   ${YELLOW}Sugerencia: Usa otro par de tokens o crea liquidez${NC}"
    exit 1
else
    echo -e "   Par: ${GREEN}$PAIR${NC}"
fi
echo ""

# 3. Verificar reservas
echo -e "${BLUE}3️⃣  Verificando reservas del par...${NC}"
RESERVES=$(cast call $PAIR "getReserves()(uint112,uint112,uint32)" --rpc-url $RPC_URL)
TOKEN0=$(cast call $PAIR "token0()(address)" --rpc-url $RPC_URL)
TOKEN1=$(cast call $PAIR "token1()(address)" --rpc-url $RPC_URL)

if [ "$TOKEN0" = "$WETH" ]; then
    RESERVE_IN=$(echo $RESERVES | cut -d' ' -f1)
    RESERVE_OUT=$(echo $RESERVES | cut -d' ' -f2)
else
    RESERVE_IN=$(echo $RESERVES | cut -d' ' -f2)
    RESERVE_OUT=$(echo $RESERVES | cut -d' ' -f1)
fi

echo -e "   Token0: ${GREEN}$TOKEN0${NC}"
echo -e "   Token1: ${GREEN}$TOKEN1${NC}"
echo -e "   ReserveIn (WETH): $(cast --to-unit $RESERVE_IN ether) WETH"
echo -e "   ReserveOut (USDC): $(cast --to-unit $RESERVE_OUT 6) USDC"
echo ""

# 4. Verificar balances
echo -e "${BLUE}4️⃣  Verificando balances...${NC}"
show_balance $WETH 18 "WETH"
show_balance $USDC 6 "USDC"
ETH_BALANCE=$(cast balance $USER_ADDRESS --rpc-url $RPC_URL)
echo -e "   ${GREEN}ETH balance: $(cast --to-unit $ETH_BALANCE ether) ETH${NC}"
echo ""

# 5. Verificar y configurar aprobaciones
echo -e "${BLUE}5️⃣  Verificando aprobaciones...${NC}"
WETH_ALLOWANCE=$(cast call $WETH "allowance(address,address)(uint256)" $USER_ADDRESS $SWAP_MODULE --rpc-url $RPC_URL)
MAX_UINT="0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff"

if [ "$WETH_ALLOWANCE" = "0x0" ] || [ "$WETH_ALLOWANCE" = "0" ]; then
    echo -e "   ${YELLOW}Aprobando WETH...${NC}"
    read -p "¿Aprobar WETH para SwapModule? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        cast send $WETH "approve(address,uint256)" \
          $SWAP_MODULE $MAX_UINT \
          --rpc-url $RPC_URL \
          --account $WALLET \
          --json > /dev/null 2>&1
        echo -e "   ${GREEN}✅ WETH aprobado${NC}"
    fi
else
    echo -e "   ${GREEN}✅ WETH ya aprobado${NC}"
fi

USDC_ALLOWANCE=$(cast call $USDC "allowance(address,address)(uint256)" $USER_ADDRESS $SWAP_MODULE --rpc-url $RPC_URL)
if [ "$USDC_ALLOWANCE" = "0x0" ] || [ "$USDC_ALLOWANCE" = "0" ]; then
    echo -e "   ${YELLOW}Aprobando USDC...${NC}"
    read -p "¿Aprobar USDC para SwapModule? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        cast send $USDC "approve(address,uint256)" \
          $SWAP_MODULE $MAX_UINT \
          --rpc-url $RPC_URL \
          --account $WALLET \
          --json > /dev/null 2>&1
        echo -e "   ${GREEN}✅ USDC aprobado${NC}"
    fi
else
    echo -e "   ${GREEN}✅ USDC ya aprobado${NC}"
fi
echo ""

# 6. Calcular amountOut
echo -e "${BLUE}6️⃣  Calculando amountOut...${NC}"
AMOUNT_IN="1000000000000000000"  # 1 WETH
echo -e "   AmountIn: ${GREEN}1 WETH${NC}"

AMOUNT_OUT=$(cast call $SWAP_MODULE "getAmountOut(uint256,uint256,uint256)(uint256)" \
  $AMOUNT_IN $RESERVE_IN $RESERVE_OUT \
  --rpc-url $RPC_URL 2>/dev/null || echo "0")

if [ "$AMOUNT_OUT" != "0" ] && [ -n "$AMOUNT_OUT" ]; then
    AMOUNT_OUT_USDC=$(cast --to-unit $AMOUNT_OUT 6)
    echo -e "   AmountOut esperado: ${GREEN}$AMOUNT_OUT_USDC USDC${NC}"
    
    # Calcular amountOutMin (95% del esperado)
    AMOUNT_OUT_MIN=$(printf "%.0f" $(echo "scale=0; $AMOUNT_OUT * 95 / 100" | bc))
    AMOUNT_OUT_MIN_USDC=$(cast --to-unit $AMOUNT_OUT_MIN 6)
    echo -e "   AmountOutMin (95%): ${YELLOW}$AMOUNT_OUT_MIN_USDC USDC${NC}"
else
    echo -e "   ${RED}❌ Error calculando amountOut${NC}"
    exit 1
fi
echo ""

# 7. Simular swap
echo -e "${BLUE}7️⃣  Simulando swap...${NC}"
SIMULATED_OUT=$(cast call $SWAP_MODULE "swapExactInputSingle(address,address,uint256,uint256)(uint256)" \
  $WETH $USDC $AMOUNT_IN $AMOUNT_OUT_MIN \
  --from $USER_ADDRESS \
  --rpc-url $RPC_URL 2>/dev/null || echo "0")

if [ "$SIMULATED_OUT" != "0" ] && [ -n "$SIMULATED_OUT" ]; then
    SIMULATED_OUT_USDC=$(cast --to-unit $SIMULATED_OUT 6)
    echo -e "   ${GREEN}✅ Simulación exitosa${NC}"
    echo -e "   AmountOut simulado: ${GREEN}$SIMULATED_OUT_USDC USDC${NC}"
else
    echo -e "   ${RED}❌ Error en la simulación${NC}"
    exit 1
fi
echo ""

# 8. Preguntar si ejecutar swap real
echo -e "${BLUE}8️⃣  ¿Ejecutar swap real?${NC}"
read -p "¿Deseas ejecutar el swap de 1 WETH → USDC? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo -e "   ${YELLOW}Ejecutando swap...${NC}"
    TX_OUTPUT=$(cast send $SWAP_MODULE "swapExactInputSingle(address,address,uint256,uint256)" \
      $WETH $USDC $AMOUNT_IN $AMOUNT_OUT_MIN \
      --rpc-url $RPC_URL \
      --account $WALLET \
      --json 2>&1)
    
    if echo "$TX_OUTPUT" | grep -q "transactionHash"; then
        TX_HASH=$(echo "$TX_OUTPUT" | jq -r '.transactionHash' 2>/dev/null || echo "unknown")
        echo -e "   ${GREEN}✅ Swap ejecutado!${NC}"
        echo -e "   Transaction hash: ${BLUE}$TX_HASH${NC}"
        echo ""
        
        # Esperar un poco y verificar balances
        echo -e "${BLUE}9️⃣  Verificando balances después del swap...${NC}"
        sleep 3
        show_balance $WETH 18 "WETH"
        show_balance $USDC 6 "USDC"
    else
        echo -e "   ${RED}❌ Error ejecutando swap${NC}"
        echo "$TX_OUTPUT"
        exit 1
    fi
else
    echo -e "   ${YELLOW}Swap cancelado${NC}"
fi

echo ""
echo -e "${GREEN}✅ Pruebas completadas!${NC}"

