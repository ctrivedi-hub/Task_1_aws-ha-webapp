#!/bin/bash
#===============================================================================
# USERDATA.SH - EC2 Instance Bootstrap Script
#===============================================================================
# This script runs automatically when each EC2 instance launches.
# It installs Apache web server and creates a simple HTML page.
#
# The page displays:
# - Instance ID (to verify load balancing is working)
# - Availability Zone (to verify multi-AZ deployment)
# - Current time (to verify the page is live)
#===============================================================================

# Exit on any error
set -e

# Update system packages
yum update -y

# Install Apache web server
yum install -y httpd

# Start Apache and enable it to start on boot
systemctl start httpd
systemctl enable httpd

# Get instance metadata (who am I?)
# These are special URLs that only work from inside an EC2 instance
TOKEN=$(curl -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600" 2>/dev/null)
INSTANCE_ID=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id 2>/dev/null)
AVAILABILITY_ZONE=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone 2>/dev/null)
PRIVATE_IP=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/local-ipv4 2>/dev/null)

# Create a beautiful HTML page
cat > /var/www/html/index.html << 'HTMLEOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>HA Web App - AWS Demo</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }
        
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            min-height: 100vh;
            display: flex;
            justify-content: center;
            align-items: center;
            background: linear-gradient(135deg, #1a1a2e 0%, #16213e 50%, #0f3460 100%);
            color: #fff;
            padding: 20px;
        }
        
        .container {
            background: rgba(255, 255, 255, 0.1);
            backdrop-filter: blur(10px);
            border-radius: 20px;
            padding: 40px;
            max-width: 600px;
            width: 100%;
            box-shadow: 0 8px 32px rgba(0, 0, 0, 0.3);
            border: 1px solid rgba(255, 255, 255, 0.1);
        }
        
        h1 {
            text-align: center;
            margin-bottom: 10px;
            font-size: 2.5rem;
            background: linear-gradient(90deg, #00d9ff, #00ff88);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
        }
        
        .subtitle {
            text-align: center;
            color: #888;
            margin-bottom: 30px;
            font-size: 1.1rem;
        }
        
        .status {
            display: flex;
            align-items: center;
            gap: 10px;
            margin-bottom: 20px;
            padding: 15px;
            background: rgba(0, 255, 136, 0.1);
            border-radius: 10px;
            border-left: 4px solid #00ff88;
        }
        
        .status-dot {
            width: 12px;
            height: 12px;
            background: #00ff88;
            border-radius: 50%;
            animation: pulse 2s infinite;
        }
        
        @keyframes pulse {
            0%, 100% { opacity: 1; }
            50% { opacity: 0.5; }
        }
        
        .info-grid {
            display: grid;
            gap: 15px;
        }
        
        .info-card {
            background: rgba(255, 255, 255, 0.05);
            padding: 20px;
            border-radius: 12px;
            border: 1px solid rgba(255, 255, 255, 0.1);
        }
        
        .info-card label {
            display: block;
            color: #00d9ff;
            font-size: 0.85rem;
            text-transform: uppercase;
            letter-spacing: 1px;
            margin-bottom: 8px;
        }
        
        .info-card .value {
            font-size: 1.3rem;
            font-weight: 600;
            font-family: 'Consolas', monospace;
        }
        
        .footer {
            margin-top: 30px;
            text-align: center;
            color: #666;
            font-size: 0.9rem;
        }
        
        .refresh-btn {
            display: block;
            width: 100%;
            margin-top: 20px;
            padding: 15px;
            background: linear-gradient(90deg, #00d9ff, #00ff88);
            border: none;
            border-radius: 10px;
            color: #1a1a2e;
            font-size: 1rem;
            font-weight: 600;
            cursor: pointer;
            transition: transform 0.2s, box-shadow 0.2s;
        }
        
        .refresh-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 5px 20px rgba(0, 217, 255, 0.3);
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 HA Web App</h1>
        <p class="subtitle">Highly Available Architecture Demo</p>
        
        <div class="status">
            <div class="status-dot"></div>
            <span>Instance is healthy and serving traffic</span>
        </div>
        
        <div class="info-grid">
            <div class="info-card">
                <label>Instance ID</label>
                <div class="value" id="instance-id">INSTANCE_ID_PLACEHOLDER</div>
            </div>
            
            <div class="info-card">
                <label>Availability Zone</label>
                <div class="value" id="az">AZ_PLACEHOLDER</div>
            </div>
            
            <div class="info-card">
                <label>Private IP</label>
                <div class="value" id="ip">IP_PLACEHOLDER</div>
            </div>
            
            <div class="info-card">
                <label>Last Refresh</label>
                <div class="value" id="time"></div>
            </div>
        </div>
        
        <button class="refresh-btn" onclick="location.reload()">
            🔄 Refresh Page (Test Load Balancing)
        </button>
        
        <p class="footer">
            Refresh multiple times to see requests distributed across instances
        </p>
    </div>
    
    <script>
        // Update time every second
        function updateTime() {
            document.getElementById('time').textContent = new Date().toLocaleString();
        }
        updateTime();
        setInterval(updateTime, 1000);
    </script>
</body>
</html>
HTMLEOF

# Replace placeholders with actual instance metadata
sed -i "s/INSTANCE_ID_PLACEHOLDER/$INSTANCE_ID/g" /var/www/html/index.html
sed -i "s/AZ_PLACEHOLDER/$AVAILABILITY_ZONE/g" /var/www/html/index.html
sed -i "s/IP_PLACEHOLDER/$PRIVATE_IP/g" /var/www/html/index.html

# Ensure Apache can read the file
chmod 644 /var/www/html/index.html

echo "Web server setup complete!"


