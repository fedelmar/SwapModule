# Instrucciones de Deployment a Tenderly

## Configuración Completada ✅

1. **Archivo .env actualizado** con el RPC de Tenderly:
   ```
   TENDERLY_RPC_URL=https://virtual.mainnet.us-east.rpc.tenderly.co/44821d8c-a5a5-4c7a-aca7-a37de256047a
   ```

2. **foundry.toml configurado** con el endpoint RPC de Tenderly

3. **Script de deploy actualizado** (`script/Deploy.s.sol`)

## Comandos de Deployment

### Opción 1: Usando el endpoint RPC directamente
```bash
source .env
forge script script/Deploy.s.sol:DeployScript \
  --rpc-url $TENDERLY_RPC_URL \
  --broadcast \
  -vvvv
```

### Opción 2: Usando el alias de RPC configurado
```bash
source .env
forge script script/Deploy.s.sol:DeployScript \
  --rpc-url tenderly \
  --broadcast \
  -vvvv
```

### Opción 3: Con wallet guardada en Foundry (RECOMENDADO)
```bash
source .env
forge script script/Deploy.s.sol:DeployScript \
  --rpc-url tenderly \
  --account wallet \
  --broadcast \
  -vvvv
```

O si tu wallet se llama diferente, reemplaza "wallet" con el nombre:
```bash
source .env
forge script script/Deploy.s.sol:DeployScript \
  --rpc-url tenderly \
  --account <nombre_de_tu_wallet> \
  --broadcast \
  -vvvv
```

### Opción 4: Con clave privada desde .env
Primero agrega tu clave privada al .env:
```bash
echo "PRIVATE_KEY=tu_clave_privada_sin_0x" >> .env
```

Luego ejecuta:
```bash
source .env
forge script script/Deploy.s.sol:DeployScript \
  --rpc-url tenderly \
  --broadcast \
  -vvvv
```

## Notas Importantes

- **Tenderly Virtual Network** es un fork de Mainnet, así que usa las direcciones de Mainnet
- El **Uniswap V2 Factory** usado es: `0x5C69bEe701ef814a2B6a3EDD4B1652CB9cc5aA6f` (Mainnet)
- Asegúrate de tener ETH en tu cuenta de deployer en Tenderly
- El script verificará automáticamente que el deployment sea correcto

## Verificación del Deployment

Después del deploy, el script mostrará:
- Dirección del contrato desplegado
- Dirección del Factory verificado
- Resumen del deployment

## Solución de Problemas

Si obtienes errores de conexión:
1. Verifica que el RPC URL de Tenderly esté correcto en el .env
2. Verifica que tengas fondos en la cuenta de deployer
3. Verifica la conectividad de red
