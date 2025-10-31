# SwapModule - Uniswap V2 Swap Module

Un módulo simple y educativo para realizar swaps en Uniswap V2.

## 📋 Descripción

Este contrato permite realizar intercambios de tokens ERC20 en Uniswap V2 de manera simple y directa. Diseñado con fines educativos para entender cómo funcionan los AMMs (Automated Market Makers).

## ✨ Características

- ✅ Swaps de tokens ERC20 en Uniswap V2
- ✅ Cálculo de precios usando la fórmula AMM (x * y = k)
- ✅ Protección contra slippage (`amountOutMin`)
- ✅ Código simple y bien documentado para aprendizaje

## 🚀 Inicio Rápido

### Requisitos

- [Foundry](https://getfoundry.sh/)
- Wallet con ETH para gas

### Instalación

```bash
# Clonar el repositorio
git clone <repo-url>
cd SwapModule

# Instalar dependencias
forge install

# Configurar variables de entorno
cp test.env.example test.env
# Editar test.env con tu PRIVATE_KEY
```

### Testing

```bash
# Ejecutar todos los tests
forge test

# Ejecutar tests con output verbose
forge test -vvv

# Ejecutar tests específicos
forge test --match-test test_GetAmountOut

# Ejecutar tests en fork de mainnet
forge test --fork-url $MAINNET_RPC_URL
```

### Deployment

```bash
# Configurar variables de entorno
export PRIVATE_KEY=tu_private_key
export RPC_URL=https://ethereum-rpc.publicnode.com

# Desplegar a una red
forge script script/Deploy.s.sol:DeployScript --rpc-url $RPC_URL --broadcast
```

## 📚 Uso

### 1. Intercambio de Tokens

```solidity
// Intercambiar 100 tokens de entrada por tokens de salida
swapModule.swapExactInputSingle(
    address(tokenIn),      // Dirección del token que envías
    address(tokenOut),     // Dirección del token que quieres recibir
    100 ether,             // Cantidad exacta de entrada
    95 ether               // Cantidad mínima de salida aceptada (5% slippage)
);
```

### 2. Calcular Precio

```solidity
// Calcular cuánto recibirás de un swap
uint256 amountOut = swapModule.getAmountOut(
    100 ether,             // Cantidad de entrada
    1000 ether,            // Reserva del token de entrada
    2000 ether             // Reserva del token de salida
);
```

### 3. Verificar Par de Tokens

```solidity
// Verificar si existe un par entre dos tokens
address pair = swapModule.getPair(address(USDC), address(DAI));
```

## 🌐 Redes Soportadas

### ✅ Mainnet (Ethereum)
- Uniswap V2 Factory: `0x5C69bEe701ef814a2B6a3EDD4B1652CB9cc5aA6f`

### ✅ Sepolia Testnet
- Uniswap V2 Factory: `0xF62c03E08ada871A0bEb309762E260a7a6a880E6`
- Puedes desplegar el contrato y hacer swaps con tokens de prueba

### 📝 Para Testing Local
```bash
# Iniciar fork local de mainnet
anvil --fork-url $MAINNET_RPC_URL

# En otra terminal
forge test --rpc-url http://localhost:8545
```

## 💡 Obteniendo Tokens de Prueba

### Para Sepolia:
1. **ETH**: https://sepoliafaucet.com/ o https://www.alchemy.com/faucets/ethereum-sepolia
2. **Tokens de prueba en Uniswap V2**:
   - Busca pares existentes en Uniswap V2 de Sepolia
   - Algunos pares comunes pueden estar disponibles
   - Puedes verificar pares en: https://sepolia.etherscan.io/address/0xF62c03E08ada871A0bEb309762E260a7a6a880E6

### Para Testing con Fork:
```bash
# Ejecutar tests en fork de mainnet (gratis y fácil)
forge test --fork-url $MAINNET_RPC_URL -vvv
```

Esto te permite usar tokens reales de mainnet (DAI, USDC, WETH) sin necesidad de obtenerlos manualmente.

## 📖 Conceptos Educativos

### ¿Cómo funciona Uniswap V2?

Uniswap V2 usa el modelo de **Constant Product Market Maker**:
- Fórmula: `x * y = k` (donde x e y son las reservas de dos tokens)
- Fee del 0.3% en cada swap
- La cantidad de salida se calcula: `amountOut = (amountIn * 997 * reserveOut) / (reserveIn * 1000 + amountIn * 997)`

### Flujo de un Swap:

1. **Transferir tokens**: El usuario envía tokens al contrato
2. **Verificar par**: Se comprueba que el par de tokens existe
3. **Calcular output**: Se calcula cuántos tokens saldrán usando las reservas
4. **Ejecutar swap**: Se llama a la función `swap()` del par
5. **Verificar**: Se comprueba que se recibió al menos `amountOutMin`
6. **Transferir salida**: Se envía el token de salida al usuario

## 🔧 Estructura del Proyecto

```
SwapModule/
├── src/
│   └── SwapModule.sol      # Contrato principal
├── test/
│   └── SwapModule.t.sol     # Tests del contrato
├── script/
│   └── Deploy.s.sol         # Script de deployment
├── lib/                     # Dependencias
└── foundry.toml            # Configuración
```

## 🧪 Testing

### Tests Incluidos:

- `test_Constructor()`: Verifica el constructor
- `test_GetAmountOut()`: Prueba el cálculo de precios
- `test_GetPair()`: Verifica obtención de pares
- `test_RevertWhen_*`: Tests de manejo de errores
- `test_MockTokensExist()`: Tests con tokens mock

### Crear tus propios tokens para testing:

```solidity
// Ver MockERC20 en SwapModule.t.sol
contract TestToken {
    // Usa el contrato MockERC20 incluido
}
```

## 🔐 Seguridad

- ✅ El contrato verifica que el par existe antes del swap
- ✅ Protección contra slippage con `amountOutMin`
- ✅ Validación de reservas para evitar división por cero
- ⚠️ **TODO**: Agregar protecciones adicionales según uso

Mejoras planeadas:
- [ ] Protección contra reentrancy
- [ ] Deadline para swaps
- [ ] Soporte para multi-hop (rutas con múltiples pares)
- [ ] Eventos más detallados

## 📝 Notas

- Este contrato es una versión simplificada para fines educativos
- En producción, considera usar el router oficial de Uniswap
- Siempre prueba en testnet antes de usar en mainnet

## 🤝 Contribuir

1. Fork el proyecto
2. Crea una rama para tu feature (`git checkout -b feature/AmazingFeature`)
3. Commit tus cambios (`git commit -m 'Add some AmazingFeature'`)
4. Push a la rama (`git push origin feature/AmazingFeature`)
5. Abre un Pull Request

## 📄 Licencia

MIT

## 🙏 Agradecimientos

- Uniswap Team
- OpenZeppelin por las herramientas de seguridad
- La comunidad de Ethereum

## ❓ FAQ

**P: ¿Puedo usar este contrato en production?**
R: Está diseñado para fines educativos. Para producción, usa el router oficial de Uniswap.

**P: ¿Funciona con ETH nativo?**
R: No en esta versión. Solo con tokens ERC20. Para ETH, necesitarías envolverlo en WETH primero.

**P: ¿Cómo obtengo tokens de prueba?**
R: Ve a la sección "Obteniendo Tokens de Prueba" arriba.

**P: ¿Qué redes soporta?**
R: Cualquier red con Uniswap V2 desplegado. Ver sección "Redes Soportadas".