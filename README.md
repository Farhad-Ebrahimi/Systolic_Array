# 🚀 Dynamically Reconfigurable GEMM Systolic Array

<p align="center">
  <img src="img.png" alt="Systolic Array Architecture" width="600"/>
</p>

## 📌 Overview

This repository presents a **General Matrix Multiplication (GEMM)** accelerator based on a **dynamically reconfigurable systolic array architecture**. The design supports runtime configuration across **3×3, 4×4, and 5×5 array sizes**, enabling efficient computation for a wide range of workloads.

These array dimensions correspond to the **most commonly used kernel sizes in Convolutional Neural Networks (CNNs)** as well as in **signal and image processing applications**, making the design highly practical and application-driven.

---

## 🎯 Key Features

- 🔄 **Dynamic Reconfiguration**
  - Runtime switching between **3×3**, **4×4**, and **5×5** systolic array configurations
  - Flexible performance vs. resource trade-off

- ⚡ **Efficient GEMM Implementation**
  - Optimized for matrix multiplication workloads:
    \[
    C = A \times B
    \]

- 🧩 **Systolic Dataflow Architecture**
  - Regular, scalable processing element (PE) grid
  - High throughput with localized communication

- 🧠 **Application-Oriented Design**
  - Tailored for:
    - Convolutional Neural Networks (CNNs)
    - Digital signal processing (DSP)
    - Image processing pipelines

- 🔌 **Hardware-Friendly Implementation**
  - Designed for FPGA and ASIC deployment
  - Modular and extensible architecture

---

## 🏗️ Architecture

The design is based on a **2D systolic array of Processing Elements (PEs)**, where:

- Each PE performs **multiply-accumulate (MAC)** operations  
- Data flows rhythmically across the array  
- Intermediate results are accumulated locally  

Dynamic reconfiguration allows the system to:
- Enable/disable rows and columns
- Adapt computation size without redesign

---

## 📐 Supported Configurations

| Configuration | Use Case |
|--------------|--------|
| **3×3** | Small kernels, low-latency inference |
| **4×4** | Balanced performance and resource usage |
| **5×5** | Higher compute density for larger kernels |

---

## 🧮 GEMM Operation

The accelerator computes:

\[
C_{i,j} = \sum_{k} A_{i,k} \cdot B_{k,j}
\]

Using a pipelined systolic dataflow:
- Matrix **A** streams horizontally  
- Matrix **B** streams vertically  
- Results accumulate inside each PE  

---

## 📂 Repository Structure
