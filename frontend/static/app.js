function appState() {
    return {
        // ─────────────────────────────
        // Connection
        // ─────────────────────────────
        ws: null,
        wsConnected: false,

        // Steps
        // 0=Upload, 1=Diagnosis, 2=Doctor, 3=Treatment, 4=Complete
        step: 0,
        isProcessing: false,

        // Upload
        uploadedImage: null,
        uploadedFile: null,
        isDragging: false,

        sampleImages: [],

        // Results
        diagnosisResult: null,
        detectedRegions: [],
        doctorResult: null,
        treatmentResult: null,

        // Thoughts
        currentThought: '',
        thoughtInterval: null,
        thoughtIndex: 0,

        // Progress
        progressPercent: 0,

        // UI
        orchestratorText: "Hospital AI Ready",

        // Thought Pools
        diagnosisThoughts: [
            "Initializing vision model...",
            "Scanning medical patterns...",
            "Detecting anomalies...",
            "Cross-referencing disease database...",
            "Calculating confidence...",
            "Finalizing diagnosis..."
        ],

        doctorThoughts: [
            "Searching specialist database...",
            "Matching expertise...",
            "Checking availability...",
            "Ranking doctors...",
            "Finalizing recommendation..."
        ],

        treatmentThoughts: [
            "Generating treatment plan...",
            "Checking medicine availability...",
            "Cross-verifying protocols...",
            "Finalizing prescriptions..."
        ],

        // INIT
        async init() {
            this.connectWebSocket();
            await this.loadSampleImages();
        },

        // File input / drag & drop helpers (index.html expects these names)
        handleFileSelect(evt) {
            const files = evt?.target?.files;
            if (files && files[0]) {
                this.processFile(files[0]);
            }
        },

        handleDrop(evt) {
            // evt may be a DropEvent with dataTransfer
            const dt = evt?.dataTransfer || evt?.target;
            const files = dt?.files;
            if (files && files[0]) {
                this.processFile(files[0]);
            }
            this.isDragging = false;
        },

        // ─────────────────────────────
        // WebSocket
        // ─────────────────────────────
        connectWebSocket() {
            const protocol = location.protocol === 'https:' ? 'wss:' : 'ws:';
            this.ws = new WebSocket(`${protocol}//${location.host}/ws`);

            this.ws.onopen = () => this.wsConnected = true;

            this.ws.onclose = () => {
                this.wsConnected = false;
                setTimeout(() => this.connectWebSocket(), 3000);
            };

            this.ws.onmessage = (event) => {
                const data = JSON.parse(event.data);
                this.handleMessage(data);
            };
        },

        // ─────────────────────────────
        // EVENT HANDLER (UPDATED CORE)
        // ─────────────────────────────
        handleMessage(data) {

            switch (data.type) {

                // Upload done
                case 'upload_complete':
                    this.step = 1;
                    this.startThoughts('diagnosis');
                    this.simulateProgress();
                    this.orchestratorText = "Analyzing Scan...";
                    break;

                // ✅ Vision → Diagnosis Mapping
                case 'vision_complete':
                    this.stopThoughts();

                    this.diagnosisResult = {
                        disease: this.mapToDisease(data.item_type),
                        severity: this.estimateSeverity(data.item_count),
                        confidence: data.confidence,
                        summary: data.summary
                    };

                    this.detectedRegions = data.bounding_boxes || [];

                    this.orchestratorText = "Diagnosis Complete";

                    setTimeout(() => {
                        this.step = 2;
                        this.startThoughts('doctor');
                        this.orchestratorText = "Finding Specialist...";
                    }, 1500);

                    break;

                // ✅ Supplier → Doctor Mapping
                case 'memory_complete':
                    this.stopThoughts();

                    this.doctorResult = {
                        name: data.supplier || "Dr. Unknown",
                        specialization: this.mapSpecialization(),
                        experience: "10+ years"
                    };

                    this.orchestratorText = "Doctor Matched";

                    setTimeout(() => {
                        this.step = 3;
                        this.startThoughts('treatment');
                        this.generateTreatment();
                    }, 1500);

                    break;

                // Final Action
                case 'order_placed':
                    this.stopThoughts();

                    this.orchestratorText = "Treatment Ready";
                    this.progressPercent = 100;
                    this.step = 4;
                    this.isProcessing = false;

                    break;

                // Optional thinking stream
                case 'thinking_update':
                    if (data.steps && data.steps.length > 0) {
                        this.currentThought = data.steps[data.steps.length - 1].thought;
                    }
                    break;
            }
        },

        // ─────────────────────────────
        // SMART MAPPERS 🧠
        // ─────────────────────────────
        mapToDisease(type) {
            if (!type) return "Unknown Condition";

            const t = type.toLowerCase();

            if (t.includes("lung")) return "Pneumonia";
            if (t.includes("brain")) return "Brain Tumor";
            if (t.includes("fracture")) return "Bone Fracture";
            if (t.includes("box")) return "Abnormal Mass Detected";

            return "General Anomaly";
        },

        estimateSeverity(count) {
            if (count > 10) return "High";
            if (count > 5) return "Medium";
            return "Low";
        },

        mapSpecialization() {
            const disease = this.diagnosisResult?.disease || "";

            if (disease.includes("Pneumonia")) return "Pulmonologist";
            if (disease.includes("Brain")) return "Neurologist";
            if (disease.includes("Fracture")) return "Orthopedic";

            return "General Physician";
        },

        generateTreatment() {
            const disease = this.diagnosisResult?.disease || "";

            this.treatmentResult = {
                plan: `Treatment plan for ${disease}`,
                medicines: [
                    "Paracetamol",
                    "Antibiotics",
                    "Rest & Monitoring"
                ]
            };
        },

        // ─────────────────────────────
        // Thoughts Engine
        // ─────────────────────────────
        startThoughts(type) {
            let thoughts = [];

            if (type === 'diagnosis') thoughts = this.diagnosisThoughts;
            if (type === 'doctor') thoughts = this.doctorThoughts;
            if (type === 'treatment') thoughts = this.treatmentThoughts;

            this.thoughtIndex = 0;
            this.currentThought = thoughts[0];

            const loop = () => {
                this.thoughtInterval = setTimeout(() => {
                    this.thoughtIndex = (this.thoughtIndex + 1) % thoughts.length;
                    this.currentThought = thoughts[this.thoughtIndex];
                    loop();
                }, 1200 + Math.random() * 1000);
            };

            loop();
        },

        stopThoughts() {
            clearTimeout(this.thoughtInterval);
            this.currentThought = '';
        },

        // ─────────────────────────────
        // Progress
        // ─────────────────────────────
        simulateProgress() {
            this.progressPercent = 0;

            const interval = setInterval(() => {
                if (this.progressPercent < 90) {
                    this.progressPercent += 3;
                } else {
                    clearInterval(interval);
                }
            }, 300);
        },

        // ─────────────────────────────
        // Upload
        // ─────────────────────────────
        processFile(file) {
            this.uploadedFile = file;

            const reader = new FileReader();
            reader.onload = (e) => {
                this.uploadedImage = e.target.result;
            };
            reader.readAsDataURL(file);
        },

        async startAnalysis() {
            if (!this.uploadedFile || this.isProcessing) return;

            this.isProcessing = true;

            const formData = new FormData();
            formData.append('file', this.uploadedFile);

            await fetch('/api/analyze', {
                method: 'POST',
                body: formData
            });
        },

        resetUpload() {
            this.stopThoughts();

            this.uploadedImage = null;
            this.uploadedFile = null;
            this.step = 0;
            this.isProcessing = false;

            this.diagnosisResult = null;
            this.doctorResult = null;
            this.treatmentResult = null;

            this.orchestratorText = "Hospital AI Ready";
        },

        async loadSampleImages() {
            try {
                const res = await fetch('/api/test-images');
                const data = await res.json();
                this.sampleImages = data.images || [];
            } catch (e) {
                console.error(e);
            }
        }
    };
}

window.appState = appState;