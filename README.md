> ⚠️ **Usage Warning**  
> This project is provided for **personal and educational use only**.  
> - ❌ Commercial use or reselling is **strictly prohibited**.  
> - ✅ You may use or modify this project for improvement purposes, **but proper credit to the original owner is required**.  
> 
> Please respect the licensing terms when using this project.

<img width="1093" height="729" alt="Akizzz-Panel Dashboard" src="https://github.com/user-attachments/assets/edc6506c-1d7c-4e95-b993-2ea9a59230e8" />

# Akizzz-Panel
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
[![Python](https://img.shields.io/badge/Python-3.8%2B-green.svg)](https://www.python.org/)
[![Flask](https://img.shields.io/badge/Flask-2.2.5-lightgrey.svg)](https://flask.palletsprojects.com/)

Akizzz-Panel is a modern, Flask-based traffic monitoring and management panel for X-UI. It provides real-time user traffic statistics, server monitoring, and an intuitive web interface for managing VPN users.

## ✨ Features

- 📊 **User Traffic Monitoring** - Track upload, download, and total bandwidth usage
- 🔍 **Direct User Lookup** - Access user stats via `/user/<username>` routes
- 🖥️ **Server Status** - Real-time CPU, RAM, disk, and network monitoring
- 🌍 **Geo-Location** - Automatic server location detection
- 🔒 **SSL Support** - Automatic SSL certificate generation via Let's Encrypt
- 🚀 **Lightweight** - Built with Flask and optimized for performance
- 📱 **Responsive UI** - Works seamlessly on desktop and mobile devices

## 🚀 Quick Installation

### Prerequisites
- Ubuntu/Debian-based Linux server
- Root or sudo access
- X-UI panel installed with database at `/etc/x-ui/x-ui.db`
- Domain name pointing to your server (for SSL)

### Installation Steps

**Step 1:** Check your current OS username
```bash
whoami
```

**Step 2:** Run the installation script
```bash
bash <(curl -s https://raw.githubusercontent.com/Akila-Widuruwan/Akizzz-Panel/main/Akizzz-Panel.sh)
```

**Step 3:** Follow the prompts
- Choose option `1` to install
- Enter your domain name
- Enter port (default: 5000)
- Enter version or leave blank for latest

The installer will automatically:
- ✅ Install all dependencies
- ✅ Set up Python virtual environment
- ✅ Generate SSL certificates
- ✅ Configure systemd service
- ✅ Start Akizzz-Panel

## ⚙️ Important Notes

### Required Ports
- **Port 80**: Must be open for SSL certificate generation (temporary)
- **Port 5000**: Default application port (or your custom port)

To open ports:
```bash
sudo ufw allow 80/tcp
sudo ufw allow 5000/tcp
```

### Database Requirements
Akizzz-Panel requires the X-UI database to be accessible at:
```
/etc/x-ui/x-ui.db
```

The installer will automatically set proper permissions.

## 🌐 Accessing Your Panel

Once installed, access your panel at:

- **HTTP**: `http://your-domain.com:5000`
- **HTTPS**: `https://your-domain.com:5000` (if SSL enabled)

### Direct User Lookup
You can access user stats directly via URL:
```
https://your-domain.com:5000/user/username
```

## 📋 Management Commands

### Check Service Status
```bash
sudo systemctl status akizzz-panel
```

### View Logs
```bash
sudo tail -f /var/log/akizzz-panel.log
```

### Restart Service
```bash
sudo systemctl restart akizzz-panel
```

### Stop Service
```bash
sudo systemctl stop akizzz-panel
```

## 🗑️ Uninstallation

To completely remove Akizzz-Panel:

```bash
bash <(curl -s https://raw.githubusercontent.com/Akila-Widuruwan/Akizzz-Panel/main/rm-akizzz.sh)
```

Or use the installer menu option `2`.

## 🛠️ API Endpoints

Akizzz-Panel provides several API endpoints:

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/` | GET | Main dashboard |
| `/user/<username>` | GET | Direct user lookup |
| `/usage` | POST | User traffic lookup (form data) |
| `/server-status` | GET | Server metrics (CPU, RAM, disk) |
| `/server-location` | GET | Server geo-location |
| `/net-live` | GET | Live network speed (Mbps) |
| `/ping` | GET | Health check |

## 🔧 Configuration

### Environment Variables
The application uses these environment variables:
- `DB_PATH`: Path to X-UI database (default: `/etc/x-ui/x-ui.db`)
- `PORT`: Application port (default: `5000`)
- `DOMAIN`: Your domain name (used for SSL)

### Systemd Service
Service file location: `/etc/systemd/system/akizzz-panel.service`

## 📦 Dependencies

- Python 3.8+
- Flask 2.2.5
- Werkzeug 2.2.3
- Gunicorn
- psutil
- requests
- qrcode

All dependencies are automatically installed during setup.

## 🐛 Troubleshooting

### Service Won't Start
Check logs for errors:
```bash
sudo journalctl -u akizzz-panel -n 50
```

### Database Errors
Verify database exists and has correct permissions:
```bash
ls -la /etc/x-ui/x-ui.db
```

### SSL Certificate Issues
If SSL generation fails:
1. Ensure port 80 is open and accessible
2. Verify domain DNS is correctly configured
3. Check if nginx/apache is using port 80

## 📄 License

This project is licensed under the MIT License.

## 👨‍💻 Author

**Akila Widuruwan**
- GitHub: [@Akila-Widuruwan](https://github.com/Akila-Widuruwan)

## 🤝 Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues.

## ⭐ Support

If you find this project useful, please give it a star on GitHub!

---

**Note**: This project is for personal and educational use. Commercial use is prohibited without permission.
