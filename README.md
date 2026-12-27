# HEC-RAS 2D Muçum (RS), cheia de maio/2024

Este repositório guarda os workflows que rodam no GitHub Actions a simulação hidrodinâmica 2D da cheia de maio de 2024
em Muçum (Taquari com a foz do Guaporé, de Santa Tereza até perto de Encantado). O programa é o HEC-RAS 7.0.2, sem
interface, em `windows-latest`. Entradas (terreno, contornos) e resultados trafegam **criptografados** (AES-256, chave
em segredo do repositório). Por isso, aqui só há texto do projeto, parâmetros e scripts.

Estado em 27/12/2026.

## Caso oficial: `m1_072` (equações completas)

| Item | Valor |
|---|---|
| Malha | 25 m, com a calha do Taquari como polígono de classificação de Manning |
| Equações | completas (`UNET D2 Equation = 2`) |
| Manning | calha 0,060, planície 0,106 |
| Vazão de pico na entrada | Taquari ~14.600 m³/s; Guaporé ~1.900 m³/s |
| Marcas de cheia do SGB em Muçum | 11 marcas, viés +0,08 m, RMSE 0,20 m (todas entre −0,32 e +0,33 m) |
| Marcas de Encantado | 4 marcas, viés −0,39 m |
| Régua de Muçum (86510000) | pico simulado 0,68 m acima da telemetria; crista +0,4 h |
| Régua de Santa Tereza (86472600) | pico +1,36 m; crista ~3,8 h adiantada |

A rodada de 25 m que gerou esses números vai até 03/05/2024 12h. A rodada do período inteiro (até 08/05) está em
andamento.

### Para que serve e para que não serve
- **Serve** para a mancha e o nível máximo da água na cidade de Muçum. Com ±0,3 m no nível, a borda da mancha
  desloca 1–4 m e a área muda menos de 1 %.
- **Não serve** para:
  - o trecho de Santa Tereza (pico +1,4 m);
  - a hora exata do pico;
  - a vazão como valor calibrado, porque vários pares Manning × vazão acertam as marcas.
- A velocidade na planície depende do caso. A mediana do máximo de profundidade × velocidade na cidade vai de
  1,4 a 2,3 m²/s entre os casos que acertam as marcas. Usar esse intervalo, não um número único.

## Como foi calibrado
- **Datum.** Tudo está em altitude ortométrica. O zero da régua de Muçum é 33,96 m, o mesmo que o SGB usou para
  reduzir as marcas, e confere com o espelho d'água do LiDAR. O zero de Santa Tereza é 51,58 m e pode estar
  0,4–0,7 m alto.
- **Relógio.** A telemetria de Muçum estava ~1h45 adiantada entre out/2023 e ago/2024. A avaliação usa −105 min.
- **Marcas.** O nível máximo é lido na célula *molhada* mais próxima de cada marca do SGB. A célula mais próxima
  pode estar seca e devolver a cota do terreno.
  - Fica fora só a MCM13, 5 m abaixo das vizinhas.
  - A marca "Ref. Réguas" entra: ela concorda com as marcas vizinhas.
  - O pico da telemetria fica 0,15–0,84 m abaixo das quatro marcas a até 430 m da régua. Por isso, o pico da régua
    não decide o caso.
- **Varreduras** (malha 50 m, hipercubo latino; `varredura/casos.json`, um `.u01` por caso). Variam o Manning da
  calha e da planície, a escala e o deslocamento no tempo das duas entradas, a recessão e a declividade da saída.
  - Modos de entrada (`VAR_MODO`): o Taquari segue a forma do nível de Muçum ou de Santa Tereza. O Guaporé vem do
    nível de Muçum, do resíduo do balanço ou de um modelo hidrológico. Nenhum posto do Guaporé tem dado em mai/2024.
  - Os `.u01` com saída do modelo hidrológico estão cifrados (`*.u01.enc`).
- **Equações completas.** Com onda difusiva, só um Manning alto compensava. Com as mesmas vazões e equações
  completas, o nível em Muçum subia 1,4–1,7 m. A recalibração com equações completas (série `m1`) resolveu as
  marcas MCM09 e MCM10, que a onda difusiva deixava 0,4–0,9 m baixas.

## Limites conhecidos
- O pico da régua de Muçum, a jusante, vem ~2,5 h **antes** do de Santa Tereza, a montante. Uma única onda de
  entrada pelo Taquari não reproduz isso. A crista de Santa Tereza é um platô de ~20 h com três ondulações, e o
  Guaporé entra 1,9 km abaixo da régua de Muçum.
- A hora em Santa Tereza é controlada pela antecipação da entrada do Taquari, não pelo contorno de jusante.

## Workflows
- `hecras2d-mucum-varredura.yml`: roda os casos listados em `varredura/rodar.txt`, na malha de 50 m.
- `hecras2d-mucum.yml`: rodada final em 25 m (`workflow_dispatch`, entrada `caso`). Na branch das equações
  completas, também aceita `equacao` e `fim`.
- Os demais (`sonda*`, `teste`, `cal`) são testes de instalação e calibração antigos.

## Dados que não estão aqui
- O LiDAR do MIDR é de distribuição restrita a órgãos e só entra cifrado.
- Pontos de campo também ficam fora.
- Os resultados (`resultado.npz`, GeoTIFF de profundidade e nível) ficam nos artefatos cifrados de cada rodada.
