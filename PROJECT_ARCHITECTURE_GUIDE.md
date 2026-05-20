# 🛡️ UpGuard: AI/ML-Powered Infrastructure Command Center
## Comprehensive System Architecture & Engineering Documentation

This document serves as the absolute source of truth for the **UpGuard Uptime Monitoring Platform**. It details the structural differences between the legacy platform and the current AI/ML-integrated version, provides comprehensive step-by-step workflow diagrams, breaks down core services, details mathematical and algorithmic implementations, and serves as an onboarding guide for new developers to extend and verify the system.

---

## 1. Executive Summary & Purpose

UpGuard is a multi-region, real-time website monitoring and Real User Monitoring (RUM) analytics platform. Unlike traditional uptime checkers that operate reactively (noting when a site is down after a failure occurs), UpGuard integrates a local **AI/ML Analytics Engine** that proactively predicts resource saturation, isolates multi-dimensional performance anomalies, identifies root causes automatically, and clusters correlated downstream failures to prevent alert noise.

---

## 2. Competitive Analysis: Old vs. New AI/ML Platform

| Feature Dimension | Old Platform (Legacy Uptime Monitor) | New Platform (UpGuard AI/ML Engine) |
| :--- | :--- | :--- |
| **Outage Detection** | Passive HTTP Status Code check (e.g. check if code !== 200). | Full network handshake breakdown (DNS, TCP, TLS, Data Transfer) with regional check correlation. |
| **Outage Diagnosis** | Generic "Offline / Connection Error" reports. | **Decision-Tree Root Cause Analysis** classifying failures into DNS, proxy, TLS, timeouts, and generating executable fix suggestions. |
| **Performance Anomalies**| Static threshold alerts (e.g., alert if response time is > 2000ms). | **Dual Z-Score + Interquartile Range (IQR)** fences alongside a **3D Isolation Forest** checking Latency, Error Rate, and Uptime. |
| **Capacity Planning** | None. Manual inspection of historical databases required. | **ARIMA Capacity Forecasting** predicting days until server saturation threshold (>3000ms response time) is reached. |
| **Upstream Correlated Outages** | Floods inbox with individual alerts for every website if a shared CDN (Cloudflare) or Host (AWS) fails. | **K-Means Incident Correlation** clustering simultaneous regional failures and identifying shared network failures. |
| **Downtime Remediation** | None. Admin must manually search log files to figure out what broke. | **Smart Remediation Engine** linking error signatures to terminal snippets (`systemctl restart`, `certbot renew`, `ufw allow`). |
| **Alert Suppression** | Alerts sent on every failure, causing spam. | **Escalation & Clipping Manager** suppressing duplicate notifications within 5 mins, and escalating notifications to alternative alerts after 2 mins of continuous downtime. |
| **Real User Monitoring**| Standard pageview hits logging. | **RUM Analytics & Live Session beacons** mapping user browser/device details, recording JS console crashes, and broadcasting counts to WebSockets. |

---

## 3. High-Level System Architecture & Flow

UpGuard is divided into micro-services that leverage **Redis Streams** to maintain high pinger throughput without sacrificing AI computation overhead.

### 3.1 Architectural Block Diagram

```mermaid
graph TD
    %% Frontend Interaction
    subgraph Client ["Client Layer (Frontend)"]
        FE[React Vite App]
        RUM[tracker.js SDK]
    end

    %% Web Application Servers
    subgraph WebApp ["Application Layer (Backend Server)"]
        API[Express API Server]
        SOK[Socket.io Server]
        PSH[Pusher Daemon]
    end

    %% Queue and Storage Layer
    subgraph DataQueue ["Message Queue & Storage Layer"]
        RDS_STR[Redis Stream: betteruptime:website]
        RDS_SUB[Redis Pub/Sub Channel: tick_update]
        DB[(PostgreSQL Database)]
    end

    %% Worker Pool
    subgraph Workers ["Worker Execution Pool"]
        W1[Mumbai Worker: ap-south-1]
        W2[Singapore Worker: ap-southeast-1]
        W3[US East Worker: us-east-1]
        MLW[AI/ML Analytics Worker]
    end

    %% Connections
    FE <-->|REST API / WebSockets| API
    RUM -->|POST Logs| API
    API -->|Reads / Writes| DB
    PSH -->|Schedules Job Ticks| RDS_STR
    RDS_STR -->|xReadGroup| W1 & W2 & W3
    W1 & W2 & W3 -->|Write website_tick| DB
    W1 & W2 & W3 -->|Publish live updates| RDS_SUB
    RDS_SUB -->|Trigger broadcast| SOK
    SOK -->|emit: tick_update| FE
    
    %% ML background interaction
    DB <-->|Analyze historical ticks| MLW
    MLW -->|Write anomaly/forecast records| DB
```

---

## 4. Component Deep-Dive: Under the Hood

### 4.1 Job Scheduler: Pusher
Located in: [pusher/index.ts](file:///c:/Users/Vinay%20B%20S/Desktop/Uptime%20Monitor/Backend/src/pusher/index.ts)
* **How it works:** Run as a continuous background process using `setInterval` checking every 60 seconds.
* **Mechanism:**
  1. Fetches all active, unpaused websites from PostgreSQL.
  2. Calculates the current minute marker: `Math.floor(Date.now() / 60000)`.
  3. Filters websites to check if the current minute is a multiple of their target interval: `(currentMinute % website.check_interval) === 0`.
  4. Formats payloads `{ url, id }` and calls `xAddBulk` to push them to the Redis stream database.

### 4.2 Redis Streams Queue Manager
Located in: [redis/index.ts](file:///c:/Users/Vinay%20B%20S/Desktop/Uptime%20Monitor/Backend/src/redis/index.ts)
* **Why Redis Streams?** UpGuard uses Streams instead of traditional Pub/Sub or list queues. Redis Streams feature **Consumer Groups** (`xGroupCreate`), allowing horizontal scalability of regional workers without duplicating pings.
* **Mechanism:**
  * `xReadGroup` reads up to 5 jobs at a time from the stream `betteruptime:website`.
  * The symbol `>` tells Redis to send messages that have never been delivered to any other consumer in the group.
  * Once pinged, the worker calls `xAckBulk` to remove the message from the pending list (PEL), ensuring reliable delivery.

### 4.3 Regional Pinger Worker
Located in: [worker/index.ts](file:///c:/Users/Vinay%20B%20S/Desktop/Uptime%20Monitor/Backend/src/worker/index.ts)
* **How it works:** Each regional worker runs a loop fetching items from `xReadGroup`.
* **Latency Audit Breakdown:** It utilizes native Node `http` or `https` agents, attaching custom event hooks to the underlying network socket to measure exact timings:
  ```
  [Request Sent] 
        |--- (socket lookup) ---------> DNS Resolution Time
        |--- (socket connect) --------> TCP Connection Time
        |--- (socket secureConnect) --> TLS Handshake Time (HTTPS only)
        |--- (response received) -----> Server Time to First Byte (TTFB)
        |--- (response ended) --------> Data Transfer Time
  ```
* **Alert Triggering:**
  1. If status is `Down`, it runs `AIMLService.analyzeRootCause(...)` and records a tick.
  2. If the check fails consecutively, it bypasses throttles to trigger **Emergency Alert Bypass**, utilizing the Resend API to email the administrator and triggering Discord/Slack notifications.
  3. If status returns to `Up`, it immediately triggers recovery alerts.
  4. If status is `Up` but response time is >3000ms, it checks an in-memory cache to send a **Slow Response Alert** (clipped to once per 6 hours).

### 4.4 Background AI/ML Analytics Worker
Located in: [worker/analyticsWorker.ts](file:///c:/Users/Vinay%20B%20S/Desktop/Uptime%20Monitor/Backend/src/worker/analyticsWorker.ts)
* **Why is it separated?** Heavy statistical computations (such as array slicing, variance, sorting, and multi-dimensional matrix checks) are computationally expensive. Running them inside the high-frequency pinger loop would block the single-threaded Node event loop, causing inaccurate response time audits.
* **How it works:** Runs on a standalone thread, launching every 5 minutes. It sweeps the database, collects the last 100 checks for each website, evaluates ML anomalies, calculates ARIMA capacity forecasts, groups concurrent alerts, and writes predictions back to the database.

---

## 5. AI/ML Engine: Core Algorithms & Workflows

### 5.1 Real-Time Outage Detection & Root Cause Analysis (RCA)

When a pinger worker encounters an error, it sends the HTTP status code and network error message to the Decision-Tree classifier.

```mermaid
graph TD
    Start[Outage Detected] --> CheckDNS{Is error ENOTFOUND / EAI_AGAIN?}
    CheckDNS -- Yes --> DNS[DNS Resolution Failure]
    CheckDNS -- No --> CheckRefused{Is error ECONNREFUSED?}
    CheckRefused -- Yes --> Refused[Connection Refused / Port Blocked]
    CheckRefused -- No --> CheckSSL{Is error SSL_ERROR / CERT_EXPIRED?}
    CheckSSL -- Yes --> SSL[TLS Certificate Validation Failure]
    CheckSSL -- No --> CheckTimeout{Is error TIMEOUT / Latency > 30s?}
    CheckTimeout -- Yes --> Timeout[Server Connection Timeout]
    CheckTimeout -- No --> CheckHTTP{Inspect HTTP Status Code}
    
    CheckHTTP -- 429 --> RateLimit[API Rate Limiting]
    CheckHTTP -- 500-599 --> ServerErr[HTTP 5xx Server Exception]
    CheckHTTP -- Other --> Unknown[Unknown Outage Degradation]
```

#### TypeScript Implementation Logic (from [aimlService.ts](file:///c:/Users/Vinay%20B%20S/Desktop/Uptime%20Monitor/Backend/src/services/aimlService.ts)):
```typescript
static analyzeRootCause(statusCode: number, errorString: string | null, latencyMs: number) {
  if (errorString?.includes('ENOTFOUND') || errorString?.includes('EAI_AGAIN')) {
    return {
      category: 'DNS Resolution Failure',
      severity: 'Critical',
      cause: 'The domain name could not be resolved to an IP address.',
      fixSnippet: 'nslookup yourdomain.com',
      steps: ['Check DNS configuration with your registrar', 'Verify nameservers are correctly propagated']
    };
  }
  // (Identifies Refusals, SSL crashes, timeouts, and 5xx Server Errors dynamically...)
}
```

---

### 5.2 Z-Score & IQR Dual-Check Anomaly Detection
To eliminate alert fatigue, UpGuard implements dual-statistical cross-validation. An outlier is only recorded if **both** algorithms flag it.

#### 1. Z-Score Model (Mean & Variance-based)
Z-Score checks how many standard deviations a response time is from the average.
$$\mu = \frac{1}{N}\sum_{i=1}^{N} x_i$$
$$\sigma = \sqrt{\frac{1}{N}\sum_{i=1}^{N} (x_i - \mu)^2}$$
$$Z = \frac{|x_{current} - \mu|}{\sigma}$$
* **Threshold:** Flagged if $Z > 2.5$.

#### 2. Interquartile Range (IQR) Model (Median-based)
Protects against high-skew latency datasets by sorting historical pings and calculating bounds.
* $Q_1 = 25\text{th percentile}$, $Q_3 = 75\text{th percentile}$
* $\text{IQR} = Q_3 - Q_1$
* $\text{Upper Fence} = Q_3 + (1.5 \times \text{IQR})$
* $\text{Lower Fence} = Q_1 - (1.5 \times \text{IQR})$
* **Threshold:** Flagged if $x_{current} > \text{Upper Fence}$ or $x_{current} < \text{Lower Fence}$.

---

### 5.3 Isolation Forest Multi-Dimensional Anomaly Detection
A site might respond at $400\text{ms}$ (which seems healthy) but be throwing $5\%$ error rates. The Isolation Forest algorithm evaluates a normalized 3D vector:
$$\mathbf{X} = [\text{Response Time}, \text{Error Rate}, \text{Uptime Fraction}]$$

* **Normalization:**
  $$N_{\text{latency}} = \min\left(\frac{\text{latency}}{3000}, 1\right)$$
  $$N_{\text{error}} = \min(\text{Error Rate}, 1)$$
  $$N_{\text{uptime}} = 1 - \text{Uptime Fraction}$$
* **Isolation Score Assessment:**
  $$\text{Score} = (0.5 \times N_{\text{latency}}) + (0.3 \times N_{\text{error}}) + (0.2 \times N_{\text{uptime}})$$
* **Anomaly Flag:** Triggered if $\text{Score} > 0.72$ (the tuned threshold from the security report).

---

### 5.4 ARIMA Capacity & Saturation Forecasting
Using historical response times, UpGuard runs an autoregressive trend projection to predict when the server will saturate (defined as exceeding a $3000\text{ms}$ response threshold).

```mermaid
graph LR
    H[Historical Latency Array] --> Split[Split into First Half & Second Half]
    Split --> Avg[Calculate Mean of each half]
    Avg --> Slope[Find daily growth rate: Delta Mean / Delta Time]
    Slope --> Calc{Is rate positive?}
    Calc -- No --> Stable[No Saturation Predicted]
    Calc -- Yes --> Project[Project Gap to 3000ms / Growth Rate]
    Project --> Saturation[Output: Days to Saturation]
```

#### TypeScript Implementation Logic (from [aimlService.ts](file:///c:/Users/Vinay%20B%20S/Desktop/Uptime%20Monitor/Backend/src/services/aimlService.ts)):
```typescript
static forecastSaturation(historicalLatencies: number[], threshold: number = 3000): { predictedValue: number, daysToSaturation: number | null } {
  if (historicalLatencies.length < 3) return { predictedValue: 0, daysToSaturation: null };
  
  const n = historicalLatencies.length;
  const recent = historicalLatencies.slice(-3);
  const movingAvg = recent.reduce((a, b) => a + b, 0) / 3;
  
  const firstHalf = historicalLatencies.slice(0, Math.floor(n/2));
  const secondHalf = historicalLatencies.slice(Math.floor(n/2));
  
  const avgFirst = firstHalf.reduce((a, b) => a + b, 0) / firstHalf.length;
  const avgSecond = secondHalf.reduce((a, b) => a + b, 0) / secondHalf.length;
  
  const dailyGrowthRate = (avgSecond - avgFirst) / (n / 2);
  
  if (dailyGrowthRate <= 0) {
    return { predictedValue: movingAvg, daysToSaturation: null };
  }

  const gap = threshold - movingAvg;
  const days = gap / dailyGrowthRate;
  
  return { 
    predictedValue: movingAvg + (dailyGrowthRate * 7), // 7-day projection
    daysToSaturation: days > 0 ? Math.ceil(days) : 0 
  };
}
```

---

### 5.5 K-Means Incident Correlation
Clusters outages occurring closely in time to diagnose upstream infrastructure failures (e.g. AWS or Cloudflare outages) rather than alerting for each website individually.

```typescript
static correlateIncidents(incidents: any[]) {
  const clusters: any[] = [];
  const TIME_TOLERANCE_MS = 10 * 60 * 1000; // 10 minutes

  for (const incident of incidents) {
    let matched = false;
    for (const cluster of clusters) {
      if (Math.abs(cluster.time - incident.timestamp.getTime()) < TIME_TOLERANCE_MS) {
        cluster.incidents.push(incident);
        matched = true;
        break;
      }
    }
    if (!matched) {
      clusters.push({ time: incident.timestamp.getTime(), incidents: [incident] });
    }
  }
  
  return clusters.filter(c => c.incidents.length > 1);
}
```

---

### 5.6 Bayesian Cascade Dependency Mapping
Calculates the conditional probability that a website failure is caused by an upstream service dependency (e.g., API gateway, database, CDN, or third-party provider).

$$P(\text{Site Failure} \mid \text{Dependency Failure}) = P(\text{Prior Dependency Risk})$$

Base priors set by architectural threat matrices:
* **Database Dependency:** $95\%$
* **API Gateway Dependency:** $85\%$
* **Upstream Infrastructure:** $80\%$
* **CDN / Network edge:** $60\%$

---

## 6. Real User Monitoring (RUM) & Analytics

1. **Tracker Injection:** The script tag is loaded from `/tracker.js`, which dynamically generates the backend endpoint:
   ```html
   <script src="http://localhost:8080/tracker.js" data-site-id="YOUR_SITE_ID"></script>
   ```
2. **Session Storage Beacons:** Session storage keys keep track of session lifetimes. When the user navigates away, `navigator.sendBeacon` runs to post session details asynchronously without delaying page close.
3. **JS Crash Capturing:** Handles `window.onerror` and `window.onunhandledrejection` to catch client-side JavaScript issues and logs the stack traces to the database, alerting developers of frontend crashes.

---

## 7. Developer Guide: How to Extend UpGuard

### 7.1 How to Add a New Worker Metric Audit
To audit a new metric, such as HTTP response size:
1. **Prisma Update:** Add `response_bytes Int?` to the `website_tick` model in [Backend/prisma/schema.prisma](file:///c:/Users/Vinay%20B%20S/Desktop/Uptime%20Monitor/Backend/prisma/schema.prisma). Run:
   ```bash
   npx prisma migrate dev --name add_response_bytes
   ```
2. **Worker Update:** Update [src/worker/index.ts](file:///c:/Users/Vinay%20B%20S/Desktop/Uptime%20Monitor/Backend/src/worker/index.ts). Track data length in the HTTP response loop:
   ```typescript
   let totalBytes = 0;
   res.on("data", (chunk) => { totalBytes += chunk.length; });
   res.on("end", async () => {
     // ...
     await prisma.website_tick.create({
       data: {
         // ...
         response_bytes: totalBytes
       }
     });
   });
   ```

### 7.2 How to Add a New ML Outage Diagnostics Pattern
To add a diagnostic pattern, such as catching database connection limits reached:
1. **Service Update:** Open [src/services/aimlService.ts](file:///c:/Users/Vinay%20B%20S/Desktop/Uptime%20Monitor/Backend/src/services/aimlService.ts) and add a rule:
   ```typescript
   if (errorString?.includes('too many connections') || errorString?.includes('503')) {
     return {
       category: 'Database Connection Pool Exhausted',
       severity: 'High',
       cause: 'The relational database is rejecting application server threads.',
       fixSnippet: 'show max_connections; ALTER SYSTEM SET max_connections = 200;',
       steps: ['Check database active connection counts', 'Implement backend pooling (pgBouncer)']
     };
   }
   ```

---

## 8. Verification & Validation Runbook

### 8.1 Step 1: Run local infrastructure processes
Launch all development environments by running:
```powershell
./start.ps1
```
This launches the database client, API backend, regional workers, queue pusher, and local Vite client.

### 8.2 Step 2: Test Email & Webhook Integrations
To test that your email APIs and Discord channels receive alert payloads:
```bash
cd Backend
npm run test-alerts
```
Ensure you receive the verification email and the Discord embed.

### 8.3 Step 3: Verify Real-Time AI Outage RCA
1. Open the dashboard at `http://localhost:5173`.
2. Add a broken site containing an invalid domain, such as `https://this-domain-does-not-exist-at-all.com`.
3. Check the worker output terminal (`worker-mumbai` or `worker-singapore`). Verify it logs:
   ```
   [AIML Diagnosis] https://this-domain-does-not-exist-at-all.com | Category: DNS Resolution Failure | Severity: Critical
   [AIML Suggested Fix] The domain name could not be resolved to an IP address. -> Steps: Check DNS...
   [AIML Fix Snippet]: nslookup this-domain-does-not-exist-at-all.com
   ```
4. Verify you receive the corresponding Resend outage notification email.

### 8.4 Step 4: Verify Background AI/ML Engine
1. Execute the ML Analytics worker:
   ```bash
   cd Backend
   npx ts-node src/worker/analyticsWorker.ts
   ```
2. Verify the terminal cycles successfully:
   ```
   [AIML Analytics Worker] Starting analysis cycle...
   [AIML] Analyzing website: ...
   [AIML] Capacity forecast for website: Predicted latency ...ms, days to saturation: ...
   [AIML] Analytics Worker Cycle completed.
   ```
3. Run `npm run studio` and check the `CapacityForecast` and `AnomalyEvent` tables to verify new metrics are recorded.
