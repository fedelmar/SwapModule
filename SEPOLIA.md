# Deployment en Sepolia

Guía rápida para desplegar SwapModule en Sepolia Testnet.

## 📋 Requisitos Previos

1. Tener una wallet con Sepolia ETH
2. Variables de entorno configuradas

## ⚙️ Configuración

Crea un archivo `.env` en la raíz del proyecto:

```bash
PRIVATE_KEY=tu_private_key_aqui
ETHERSCAN_API_KEY=tu_api_key_de_etherscan
```

## 🚀 Deployment

### Paso 1: Obtener ETH de Sepolia

Obtén ETH desde:
- https://sepoliafaucet.com/
- https://www.alchemy.com/faucets/ethereum-sepolia
- https://faucet.quicknode.com/ethereum/sepolia

### Paso 2: Desplegar el Contrato

```bash
forge script script/Deploy.s.sol:DeployScript \
  --rpc-url https://sepolia.infura.io/v3/TU_PROJECT_ID \
  --broadcast \
  --verify \
  -vvvv
```

**Nota**: Reemplaza `TU_PROJECT_ID` con tu ID de proyecto de Infura, o usa otro RPC de Sepolia.

### Opción Simple (sin verificación automática):

```bash
forge script script/Deploy.s.sol:DeployScript \
  --rpc-url https://eth-sepolia.g.alchemy.com/v2/TU_API_KEY \
  --broadcast \
  -vvvv
```

### Verificación Manual:

Después del deployment, verifica el contrato en Etherscan:

```bash
forge verify-contract <CONTRACT_ADDRESS> \
  src/SwapModule.sol:SwapModule \
  --chain-id 11155111 \
  --etherscan-api-key $ETHERSCAN_API_KEY
```

## 📝 Ejemplo de Uso

Una vez desplegado, puedes interactuar con el contrato:

```solidity
// Ejemplo: Intercambiar tokens
swapModule.swapExactInputSingle(
    address(tokenIn),   // Dirección del token de entrada
    address(tokenOut),  // Dirección del token de salida
    amountIn,           // Cantidad exacta a intercambiar
    amountOutMin        // Cantidad mínima aceptada
);
```

## 🔍 Verificar Deployment

1. Ve a https://sepolia.etherscan.io/
2. Busca la dirección del contrato desplegado
3. Verifica que el factory esté correctamente configurado

## 📊 Red Sepolia

- **Chain ID**: 11155111
- **Factory de Uniswap V2**: `0xF62c03E08ada871A0bEb309762E260a7a6a880E6`
- **Explorador**: https://sepolia.etherscan.io/

## 💡 Tips

- Asegúrate de tener suficiente ETH para gas
- Los pares de tokens en Sepolia pueden tener baja liquidez
- Puedes verificar pares disponibles llamando a `getPair()` en el contrato
