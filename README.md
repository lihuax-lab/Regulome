# 测序分析脚本

## 如何启动

先复制相应的 `sample.env.example`，逐样本填写输入、参考、输出路径。每个样本一个 OUT；每个组间对比也用独立 OUT。模板接头仅为示例，请按实际文库核实。准备好相应版本的工具并加入 PATH，直接运行所需的编号脚本。以下是 PRO-seq 一个样本的完整上游流程：

```bash
mkdir -p config
cp workflows/pro-seq/sample.env.example config/ctrl1.env
# 编辑 config/ctrl1.env 后执行
for stage in workflows/pro-seq/0[123]_*.sh; do
    bash "$stage" config/ctrl1.env || break
done
```

每个 shell 步骤成功后才发布 `OUT/步骤名/`，并使用锁防止同一步骤并发写入。中断后直接运行失败的那一步，再运行下一步。配置改变时请用新的 OUT 从相应输入重新组织流程；已有结果目录会被保护。示例命令均由使用者自行启动。

| 目录 | 每样本步骤 | 下游或跨样本步骤 |
|---|---|---|
| chip-seq | 01 单端修剪 → 02 人鼠竞争比对 → 03 spike-in 覆盖 | 04 使用独立 input BAM 调用峰。请先对 input 运行 01、02 |
| pro-seq | 01 单端修剪、去 rRNA → 02 联合比对 → 03 交换链并导出 5′ 端 | 04 第一、第二暂停；05 基因体积分与三条件统计 |
| pro-cap | 01 双端修剪、去 rRNA → 02 配对比对 → 03 取 R2 原链 5′ 端 → 04 每重复 HOMER 叫 TSS | 05 合并同链重叠 TSS 并按重复计数 → 06 差异分析 → 07 分组后按 600 bp 聚簇 |
| mnase-seq | 01 单端修剪 → 02 Bowtie 1 唯一比对 → 03 分染色体 iNPS → 04 选择 +1 dyad | 04 使用近端第一暂停 BED6 和 H3K4me3 峰。先取最近的下游 MainPeak，再验证其完整核小体区间有 H3K4me3 支持 |
| tt-seq | 01 双端修剪 → 02 STAR 剪接比对 → 03 按文库方向统计 exon 归属片段 | 04 合并逐样本矩阵 → 05 外参 DESeq2；这是有外参、双端、已富集新生 RNA 的模板，原 NELF 文章没有 TT-seq |

## 参考与依赖

- ChIP、PRO、PRO-cap 的联合 Bowtie2 索引需事先构建。例如把每条小鼠 FASTA 标题的第一个字符 `>` 替换为 `>mm9_`，与保持原名的 hg19 FASTA 一同交给 bowtie2-build。果蝇同理用 `dm3_`。SIZES 是**仅宿主**的两列染色体名和长度，可从相同宿主 FASTA 的 samtools faidx 结果取前两列。提供覆盖宿主和 spike 的 rDNA 索引供 PRO 类文库过滤。
- ChIP 用 Trimmomatic、Bowtie2、samtools、deepTools、MACS2；03 是有小鼠 spike-in 的单端设计，输出按每百万有效外参读数归一化的 150 bp 延伸、10 bp 分箱覆盖。未加 spike-in 的文库不要走 03。修剪质量阈值是可编辑的本地设置。
- PRO/PRO-cap 用 cutadapt、Bowtie2、samtools、BEDTools、UCSC bedGraphToBigWig、Python（pysam、NumPy、pyBigWig）。两种文库都输出正数表示丰度的 plus/minus.bw、原始单碱基 ends.bed、同样过滤后的 spike_reads.txt。后者才是计数合并的分母。PRO-cap 另外需要 HOMER 4.11、已安装的对应基因组及 R/DESeq2。链向默认适配本文的建库方法。
- MNase 用 Trimmomatic、Bowtie **1** 索引和可执行文件、samtools、BEDTools、iNPS 1.2.2。SIZES 填要做定位的染色体，每行两列；INPS 指向 iNPS 的 Python 脚本。MainPeak 区间和 dyad 都按该版本的 1-based 10 bp 网格转换为 BED；04 输出可追溯的 nearest.tsv 及最终 dyads.bed。
- TT 使用 cutadapt、STAR、samtools、支持 `--countReadPairs` 的 featureCounts、Python 和 R/DESeq2。STAR 索引、联合 GTF 的序列名要一致，外参 **gene_id** 需有独占前缀。归一化深度为分配给外参外显子的片段数。本流程是基因层面的新生 RNA 定量，不估计合成/降解速率；含内含子或基因间区的分析需要相应计数区间。
- Shell 入口依赖 Linux、Bash、flock、GNU coreutils。HOMER 需有可用的 hg19（或更换 HOMER_GENOME），不同流程可分别启用工具环境。

## PRO-seq 的暂停、重复合并和热图

04 的候选输入为已选好转录本的单碱基 TSS BED6（每行一个唯一名称）。controls.txt 每行一个未处理样本的 03_ends 目录，无表头。传入一个处理样本或已合并的处理轨道目录，目录内为 plus.bw、minus.bw。对照逐碱基取等权平均，TSS −100 至 +300 的和 ≥2、最大值 >0.2 才保留；第二暂停取第一暂停下游 +10 至 +500 最大值。全零处理窗口记 NA，并列时取转录方向先遇到的碱基。建议将长任务输出先写临时文件。

```bash
python3 workflows/pro-seq/04_pauses.py candidates.bed controls.txt run/pro/aux1h/03_ends > pauses.partial.tsv && mv pauses.partial.tsv pauses.tsv
source workflows/common/combine.sh
# 权重如为 0.6/0.4；本流程两条链均为非负值，符号因子用 1。
pool_bw rep1.plus.bw rep2.plus.bw 0.6 1 pooled.plus.bw
ratio_bw treated.plus.bw control.plus.bw 0.25 fc.plus.bw
python3 workflows/common/heatmap.py tracks.json
python3 workflows/pro-seq/05_gene_body.py tracks.json gene_bodies.bed
```

`heatmap.py` 按链组合 deepTools 矩阵，保持输入 BED 行序；依赖 deepTools 和 pyBigWig。`05_gene_body.py` 使用同一组条件轨道，另外需要 NumPy 和 SciPy。gene_bodies.bed 提供全部候选基因的 BED6 基因体区间（从暂停 +500 到 +100 kb 或 TES）。分组只使用头两列；分别对上、下调组比较后两列，使用双侧 Mann–Whitney U。tracks.json 中的路径相对此 JSON，条件顺序有意义：

```json
{
  "regions": "pause.ordered.bed",
  "tracks": {
    "baseline": ["base.plus.bw", "base.minus.bw"],
    "stimulus": ["hs.plus.bw", "hs.minus.bw"],
    "perturbed": ["aux.plus.bw", "aux.minus.bw"]
  },
  "window": [500, 500, 10],
  "out": "results/body_and_promoter"
}
```

## PRO-cap 与 TT-seq 的组间比较

各重复处理结束后，复制对应的 group.env.example，填好对照名、处理名和 MANIFEST。清单为制表符分隔，三列分别是样本名、条件和该样本的 OUT（不是步骤目录）；示例中的条件名应与配置一致：

```text
sample	condition	out
ctrl1	untreated	run/cap/ctrl1
ctrl2	untreated	run/cap/ctrl2
aux1	auxin	run/cap/aux1
aux2	auxin	run/cap/aux2
```

```bash
for stage in workflows/pro-cap/0[567]_*.sh; do
    bash "$stage" config/cap.group.env || break
done
# TT-seq 使用自己的样本清单
for stage in workflows/tt-seq/0[45]_*.sh; do
    bash "$stage" config/tt.group.env || break
done
```

两个流程均保留每重复整数计数，检查样本顺序和重复数，以外参深度除以其几何均值设置 DESeq2 size factor。默认模型为两种条件的非配对比较，BH 校正 p < 0.05 后按方向标记。PRO-cap 的这一默认模型不含 RUVg；若有原始控制特征及已核实的批次设计，应按设计调整。07 的 600 bp 是同链、同变化方向相邻区间的最大间隔，输出保留成员 ID。
