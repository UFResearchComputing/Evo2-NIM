# Evo2-NIM
Tutorial to run Evo2 NIM on HiPerGator

Evo 2 is a biological foundation model that is able to integrate information over long genomic sequences while retaining sensitivity to single-nucleotide change. The model understands the genetic code for all domains of life. Evo 2 was trained on a dataset of nearly 9 trillion nucleotides.

## Features

- 
- 
- 

<p align="center">
  <img src="images/output.jpg" alt="Output">

Input
Input Type(s): Text
Input Format(s): DNA Sequence
Input Parameters: String, One-Dimensional (1D)
The user supplies an uppercase DNA sequence which may optionally be prepended with a specifically formatted taxonomy prompt (also uppercase) for an organism. The format of this prompt is |D__[DOMAIN];P__[PHYLUM];C__[CLASS];O__[ORDER];F__[FAMILY];G__[GENUS];S__[SPECIES]|". For example, the token for Escherichia coli would be |D__BACTERIA;P__PSEUDOMONADOTA;C__GAMMAPROTEOBACTERIA;O__ENTEROBACTERALES;F__ENTEROBACTERIACEAE;G__ESCHERICHIA;S__ESCHERICHIA|. You can include a taxonomy token anywhere in your input DNA for your target organism if you want to bias the model's generated result in that direction.

Output
Output Type(s): Text
Output Format: DNA Sequence
Output Parameters: String, 1D  


## Launch Evo2 on HPG Desktop

1. Go to [OOD](https://ood.rc.ufl.edu/) and launch the HiPerGator Desktop.
  <p align="center">
  <img src="images/desktop1.png" alt="Hipergator_Desktop_1" height="350" style="margin-right: 50px;">
  <img src="images/desktop2.png" alt="Hipergator_Desktop_2" height="350">
  </p>

   **Note**: Remember to update the `SLURM Account` and `QoS` to match your group, and adjust the **job time** accordingly. 
   
2. Start a terminal and run the following commands:
   ```bash
   mkdir -p /blue/groupname/gatorlink/.cache/nim/diffdock  # Run only the first time
   export LOCAL_NIM_CACHE=/blue/groupname/gatorlink/.cache/nim/diffdock
   mkdir -p /blue/groupname/gatorlink/.cache/nim/diffdock/workspace # Run only the first time
   export LOCAL_WORKSPACE=/blue/groupname/gatorlink/.cache/nim/diffdock/workspace
   ml diffdock-nim
   diffdock
   start_server
   ```
3. Open a new terminal, use the following command to check the status of API until it returns `true`. This can take a couple of minutes.
   ```bash
   curl localhost:8000/v1/health/ready
   ```
---

## Running Inference

1. **Open a New Terminal**  
   Keep the original terminal running with the launched service.

2. **Navigate to your DESIRED job running directory**
   ```bash
   cd /blue/groupname/gatorlink/...
   ```
3. Verify the API service 
# Check readiness
curl -i http://localhost:8000/v1/health/ready

# Check liveness
curl -i http://localhost:8000/v1/health/live

# List available models
curl -s http://localhost:8000/v1/models
curl -s http://localhost:8000/v1/manifest | jq .

# Check GPU utilization
nvidia-smi

# Display the raw response
curl -s http://localhost:8000/v1/manifest
# Save the manifest to a file
curl -fsS http://localhost:8000/v1/manifest -o evo2_manifest.json

# Kill the server
ss -ltnp 'sport = :8000'
kill -TERM <PID>

case of 
cd evo2_tutorial
python3 evo2_client.py

---

## Run DiffDock NIM on HPG with Slurm

1. **Submit a SLURM batch job**  
   Use `sbatch` to start the NIM service with GPU resources, and record the name of the node where the service is running.

2. **Open a terminal to run inference**  
   Start an SSH terminal on the same node as the service to run inference.
   ```bash
   ssh node_name
   ```

---

## References
Evo 2 preprint
Evo Designer
Evo Mech Interp Visualizer
Evo 2 code
NVIDIA Blog