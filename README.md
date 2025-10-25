# Meeting-Could-Have-Been-Email-Detector

AI-powered smart contract system that analyzes calendar invites and generates diplomatic decline messages for meetings that lack agendas.

## Overview

The Meeting-Could-Have-Been-Email-Detector is a decentralized application built on the Stacks blockchain using Clarity smart contracts. This system helps professionals reclaim their time by intelligently analyzing meeting invitations and providing tools to decline unnecessary meetings diplomatically.

## Features

### Buzzword Density Analyzer
- Flags meeting invites containing corporate buzzwords above threshold
- Tracks phrases like 'synergy', 'circle back', 'touch base'
- Configurable sensitivity levels for buzzword detection
- Stores analysis results on-chain for transparency

### Calendar Tetris Optimizer
- Finds optimal 'conflicting appointment' excuses from your actual schedule
- Analyzes calendar availability patterns
- Generates contextually appropriate decline messages
- Maintains professional tone while protecting your time

## Smart Contracts

### buzzword-density-analyzer.clar
Analyzes meeting invites for corporate buzzword density and provides flagging mechanisms.

**Key Functions:**
- `analyze-invite`: Processes meeting invite text and calculates buzzword score
- `set-threshold`: Configures the acceptable buzzword density level
- `get-analysis-result`: Retrieves stored analysis for specific invites
- `flag-invite`: Marks invites exceeding the threshold

### calendar-tetris-optimizer.clar
Optimizes schedule conflicts and generates appropriate decline messages.

**Key Functions:**
- `register-appointment`: Records genuine calendar appointments
- `find-conflict`: Identifies scheduling conflicts for a given time slot
- `generate-excuse`: Creates contextually appropriate decline messages
- `get-availability`: Retrieves user's schedule for conflict detection

## Technology Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Version Control:** Git/GitHub

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/teemahabdul56-hash/Meeting-Could-Have-Been-Email-Detector.git
cd Meeting-Could-Have-Been-Email-Detector
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage

### Analyzing Meeting Invites

```clarity
;; Analyze a meeting invite for buzzword density
(contract-call? .buzzword-density-analyzer analyze-invite 
  u1 
  "Let's synergy our bandwidth to circle back on this")
```

### Finding Schedule Conflicts

```clarity
;; Find a conflicting appointment for a specific time
(contract-call? .calendar-tetris-optimizer find-conflict 
  u1609459200  ;; timestamp
  u3600)       ;; duration in seconds
```

## Project Structure

```
Meeting-Could-Have-Been-Email-Detector/
├── contracts/
│   ├── buzzword-density-analyzer.clar
│   └── calendar-tetris-optimizer.clar
├── tests/
│   ├── buzzword-density-analyzer.test.ts
│   └── calendar-tetris-optimizer.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Configuration

Edit `Clarinet.toml` to configure contract deployments and network settings.

## Development

### Adding New Features
1. Create a new branch: `git checkout -b feature/your-feature`
2. Make your changes
3. Test thoroughly: `clarinet check && npm test`
4. Submit a pull request

### Testing
```bash
# Check contract syntax
clarinet check

# Run test suite
npm test

# Run specific test file
npm test buzzword-density-analyzer.test.ts
```

## Security Considerations

- All contract functions include proper authorization checks
- User data is stored securely on-chain
- No private keys or sensitive information are stored in contracts
- Rate limiting on certain operations to prevent abuse

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Commit your changes with clear messages
4. Push to your fork
5. Submit a pull request

## License

MIT License - feel free to use this project for any purpose.

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Roadmap

- [ ] Integration with popular calendar APIs
- [ ] Machine learning model for improved buzzword detection
- [ ] Multi-language support
- [ ] Mobile application interface
- [ ] Browser extension for real-time analysis

## Acknowledgments

Built with Clarity and Clarinet by the Stacks community.

---

**Disclaimer:** This is a demonstration project. Use responsibly and always maintain professional communication with colleagues.
