# microOrdination Galaxy Tools

Galaxy工具集，用于微生物组数据的降维分析和可视化。

## 📋 工具列表

### 1. Microbiome Ordination Analysis (microord_ordination)
执行多种降维分析方法的主要工具。

**功能特点**：
- ✅ **15种降维方法**：PCA, PCoA, NMDS, t-SNE, UMAP, CA, DCA, CCA, RDA, db-RDA, MDS, LDA, PLS-DA, kPCA, ICA
- ✅ **7种距离算法**：Bray-Curtis, Jaccard, Euclidean, Manhattan, Canberra, Kulczynski, Gower
- ✅ **7种数据转换**：Log, Sqrt, Relative abundance, CLR, Hellinger, Presence/Absence
- ✅ **灵活的可视化选项**：颜色、形状、置信椭圆、点大小

## 📂 文件结构

```
microOrdination_galaxy_tools/
├── microord_ordination.xml          # Galaxy工具配置文件
├── microord_ordination.R            # R脚本实现
├── test-data/                       # 测试数据
│   ├── test_otu_table.tsv          # 示例OTU表
│   └── test_metadata.tsv           # 示例metadata
└── README.md                        # 本文件
```

## 🚀 安装到Galaxy

### 方法1：手动安装

1. 将整个文件夹复制到Galaxy的tools目录：
```bash
cp -r microOrdination_galaxy_tools /path/to/galaxy/tools/
```

2. 编辑Galaxy配置文件 `config/tool_conf.xml`，添加：
```xml
<section id="microbiome" name="Microbiome Analysis">
    <tool file="microOrdination_galaxy_tools/microord_ordination.xml"/>
</section>
```

3. 重启Galaxy服务器：
```bash
sh run.sh --restart
```

### 方法2：通过Tool Shed安装

（如果已上传到Tool Shed）

在Galaxy管理界面：
1. Admin → Search Tool Shed
2. 搜索 "microOrdination"
3. Install to Galaxy

## 📖 使用指南

### 输入文件格式

#### 1. OTU/ASV表 (必需)
Tab分隔的文本文件，格式如下：

```
        OTU1    OTU2    OTU3    OTU4
Sample1 120     85      45      92
Sample2 115     90      52      88
Sample3 125     78      48      95
```

- 第一行：特征ID（OTU/ASV）
- 第一列：样本ID
- 数值：丰度值（整数或浮点数）

#### 2. Metadata文件 (必需)
Tab分隔的文本文件，包含样本信息：

```
        Group       Treatment   Time
Sample1 Control     None        Day0
Sample2 Control     None        Day0
Sample3 Treatment1  DrugA       Day7
```

- 第一行：列名
- 第一列：样本ID（必须与OTU表匹配）
- 其他列：样本属性

### 参数说明

#### 降维方法

| 方法 | 适用场景 | 特点 |
|------|---------|------|
| **PCA** | 线性关系，数据接近正态分布 | 快速，解释性强 |
| **PCoA** | 基于距离矩阵的分析 | 灵活，支持多种距离 |
| **NMDS** | 复杂的非线性关系 | 保持距离排序，适合生态数据 |
| **t-SNE** | 探索数据聚类结构 | 揭示局部结构 |
| **UMAP** | 保持全局和局部结构 | 比t-SNE更快，更稳定 |
| **CA** | 物种-环境关系 | 适合物种丰度表 |
| **DCA** | 去除弧形效应 | 改进的CA |
| **CCA/RDA** | 约束排序，环境因子分析 | 需要环境变量 |
| **MDS** | 类似PCoA | 经典多维尺度分析 |
| **LDA** | 有监督分类 | 需要分组信息 |
| **PLS-DA** | 有监督分类 | 偏最小二乘判别分析 |
| **kPCA** | 非线性降维 | 核主成分分析 |
| **ICA** | 独立成分分析 | 识别独立信号源 |

#### 距离算法

| 距离 | 适用数据 | 特点 |
|------|---------|------|
| **Bray-Curtis** | 丰度数据 | 最常用，忽略共同缺失 |
| **Jaccard** | 存在/缺失数据 | 二元相似性 |
| **Euclidean** | 连续数据 | 欧氏距离 |
| **Manhattan** | 连续数据 | 城市街区距离 |

#### 数据转换

| 转换 | 目的 | 公式 |
|------|-----|------|
| **None** | 原始数据 | - |
| **Log** | 减少偏态 | log(x + 1) |
| **Sqrt** | 稳定方差 | sqrt(x) |
| **Relative abundance** | 标准化为比例 | x / sum(x) |
| **CLR** | 组合数据分析 | log(x / geometric_mean(x)) |
| **Hellinger** | 适合PCA | sqrt(x / sum(x)) |
| **Presence/Absence** | 二元化 | x > 0 |

### 使用示例

#### 示例1：PCoA分析（Bray-Curtis距离）

最常用的微生物组分析组合：

1. **输入**：
   - OTU表：你的物种丰度表
   - Metadata：样本分组信息
   
2. **参数**：
   - Method: `PCoA`
   - Distance: `Bray-Curtis`
   - Transform: `Relative abundance`
   - Color by: `Group`
   - Ellipse: `Yes`

3. **输出**：
   - 排序图（PDF）
   - 样本坐标（表格）
   - 分析报告（文本）

#### 示例2：NMDS分析

适合探索复杂的生态数据：

- Method: `NMDS`
- Distance: `Bray-Curtis`
- Transform: `Relative abundance`
- Dimensions: `2`

检查stress值：
- < 0.05：优秀
- < 0.10：好
- < 0.20：可用
- \> 0.20：需谨慎

#### 示例3：PCA分析

快速查看数据整体结构：

- Method: `PCA`
- Transform: `CLR` 或 `Hellinger`
- Color by: `Treatment`
- Shape by: `Time`

### 输出文件

#### 1. 排序图 (PDF)
- 高质量的可视化图表
- 包含解释方差百分比
- 可直接用于发表

#### 2. 坐标表 (Tabular)
- 每个样本在降维空间中的坐标
- 可用于进一步分析
- Tab分隔格式

#### 3. 分析报告 (TXT)
- 分析参数摘要
- 方差解释比例
- Stress值（NMDS）

## 🔬 测试工具

使用提供的测试数据验证工具安装：

```bash
# 在Galaxy的工具目录中
cd microOrdination_galaxy_tools

# 测试R脚本
Rscript microord_ordination.R \
    --input test-data/test_otu_table.tsv \
    --metadata test-data/test_metadata.tsv \
    --method pcoa \
    --distance bray \
    --transform relabund \
    --dims 2 \
    --color_by Group \
    --ellipse TRUE \
    --point_size 4 \
    --output_plot test_output.pdf \
    --output_coords test_coords.tsv \
    --output_report test_report.txt
```

## 📦 依赖包

工具需要以下R包：

**核心包（必需）：**
- `vegan` (>= 2.6): 生态统计分析
- `ggplot2` (>= 3.3): 数据可视化
- `ape` (>= 5.0): 系统发育分析
- `MASS` (>= 7.3): 统计方法
- `optparse`: 命令行参数解析

**可选包（某些方法需要）：**
- `umap`: UMAP方法
- `Rtsne`: t-SNE方法
- `fastICA`: ICA方法
- `kernlab`: kPCA方法
- `caret`: PLS-DA方法

Galaxy会自动通过conda安装这些依赖。

## 💡 最佳实践

### 1. 数据准备
- 确保样本ID在OTU表和metadata中一致
- 移除丰度极低的特征（可选）
- 检查数据中是否有缺失值

### 2. 方法选择
- **探索性分析**：先用PCoA/NMDS
- **线性关系**：使用PCA
- **环境因子**：使用CCA/RDA
- **分类问题**：使用LDA

### 3. 参数优化
- **PCoA/NMDS**：Bray-Curtis + Relative abundance
- **PCA**：CLR或Hellinger转换
- **如果压力值高**：考虑增加维度或改用其他方法

### 4. 结果解释
- 查看方差解释比例
- 检查样本分组是否清晰
- 结合统计检验（PERMANOVA）

## 🐛 故障排除

### 问题1：R包安装失败
**解决**：确保Galaxy配置了conda环境，或手动安装R包

### 问题2：样本ID不匹配
**错误**：`Error: Sample IDs don't match`
**解决**：检查OTU表和metadata的样本ID是否完全一致

### 问题3：NMDS stress值过高
**原因**：数据复杂度高或维度不够
**解决**：增加维度数量或尝试其他方法

### 问题4：内存不足
**原因**：样本或特征数量过大
**解决**：
- 过滤低丰度特征
- 减少样本数量
- 增加Galaxy的内存限制

## 📚 相关资源

### 文档
- [vegan包文档](https://cran.r-project.org/package=vegan)
- [ggplot2文档](https://ggplot2.tidyverse.org/)
- [Galaxy教程](https://training.galaxyproject.org/)

### 示例数据
- 提供的`test-data/`目录包含示例文件
- 可用于学习和测试

### 引用

如果使用此工具，请引用：

```
microOrdination (2026). Comprehensive Dimensionality Reduction 
Analysis for Microbiome Data. Galaxy Toolshed.
```

## 📞 支持

遇到问题？
- 检查输入文件格式
- 查看Galaxy日志文件
- 参考测试数据示例

## 🔄 更新日志

### v1.0.0 (2026-02-01)
- ✅ 初始版本发布
- ✅ 支持15种降维方法
- ✅ 7种距离算法
- ✅ 灵活的可视化选项
- ✅ 完整的测试数据

## 📄 许可证

MIT License

---

**开发者**: microOrdination Team  
**版本**: 1.0.0  
**更新日期**: 2026-01-31
