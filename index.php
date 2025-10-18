<?php
/**
 * Simple PHP Application
 *
 * This is a demonstration application for the DevOps challenge.
 * It displays basic information about the environment and serves as
 * a test application for containerization and deployment.
 */

// Get environment variables with defaults
$environment = getenv('APP_ENV') ?: 'production';
$version = getenv('APP_VERSION') ?: '1.0.0';
$hostname = gethostname();

// Set response headers
header('Content-Type: text/html; charset=utf-8');
header('X-Application-Version: ' . $version);

?>
<!DOCTYPE html>
<html lang="pt-BR">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>DevOps Challenge - PHP Application</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, Cantarell, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            display: flex;
            justify-content: center;
            align-items: center;
            padding: 20px;
        }

        .container {
            background: white;
            border-radius: 20px;
            box-shadow: 0 20px 60px rgba(0, 0, 0, 0.3);
            padding: 40px;
            max-width: 600px;
            width: 100%;
        }

        h1 {
            color: #667eea;
            margin-bottom: 10px;
            font-size: 2.5em;
        }

        .subtitle {
            color: #666;
            margin-bottom: 30px;
            font-size: 1.1em;
        }

        .info-grid {
            display: grid;
            gap: 15px;
            margin-top: 30px;
        }

        .info-item {
            background: #f7f7f7;
            padding: 15px;
            border-radius: 10px;
            border-left: 4px solid #667eea;
        }

        .info-label {
            font-weight: 600;
            color: #333;
            margin-bottom: 5px;
        }

        .info-value {
            color: #666;
            font-family: 'Courier New', monospace;
        }

        .status {
            display: inline-block;
            padding: 5px 15px;
            background: #48bb78;
            color: white;
            border-radius: 20px;
            font-size: 0.9em;
            font-weight: 600;
        }

        .footer {
            margin-top: 30px;
            text-align: center;
            color: #999;
            font-size: 0.9em;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 Hello, DevOps!</h1>
        <p class="subtitle">PHP Application successfully deployed</p>

        <div style="margin: 20px 0;">
            <span class="status">✓ Running</span>
        </div>

        <div class="info-grid">
            <div class="info-item">
                <div class="info-label">Environment</div>
                <div class="info-value"><?php echo htmlspecialchars($environment); ?></div>
            </div>

            <div class="info-item">
                <div class="info-label">Version</div>
                <div class="info-value"><?php echo htmlspecialchars($version); ?></div>
            </div>

            <div class="info-item">
                <div class="info-label">Hostname</div>
                <div class="info-value"><?php echo htmlspecialchars($hostname); ?></div>
            </div>

            <div class="info-item">
                <div class="info-label">PHP Version</div>
                <div class="info-value"><?php echo PHP_VERSION; ?></div>
            </div>

            <div class="info-item">
                <div class="info-label">Server Time</div>
                <div class="info-value"><?php echo date('Y-m-d H:i:s T'); ?></div>
            </div>
        </div>

        <div class="footer">
            <p>DevOps Technical Challenge - Containerized PHP Application</p>
        </div>
    </div>
</body>
</html>
