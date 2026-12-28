import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_client.dart';
import '../../shared/widgets/phone_input_field.dart';

class RegisterVenueWizardScreen extends StatefulWidget {
  final String? initialOwnerName;
  final String? initialVenueName;
  final String? initialCity;
  final String? initialSport;
  final String? initialCourts;

  const RegisterVenueWizardScreen({
    super.key,
    this.initialOwnerName,
    this.initialVenueName,
    this.initialCity,
    this.initialSport,
    this.initialCourts,
  });

  @override
  State<RegisterVenueWizardScreen> createState() => _RegisterVenueWizardScreenState();
}

class _RegisterVenueWizardScreenState extends State<RegisterVenueWizardScreen> {
  int _step = 0;

  // Step 1: General & Management (Mandatory + Optional)
  final _nameCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _managerNameCtrl = TextEditingController();
  final _managerPhoneCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _courtsCountCtrl = TextEditingController(text: '2');
  final _hourlyRateCtrl = TextEditingController(text: '2500');
  String _city = 'Lahore';

  // Step 2: Sport-Specific Mandatory + Optional Specs
  String _sport = 'Indoor Cricket';
  String _surface = 'Mat';
  final _lenCtrl = TextEditingController(text: '70');
  final _widCtrl = TextEditingController(text: '12');
  final _heiCtrl = TextEditingController(text: '18');
  bool _floodlights = true;
  bool _ups = true;
  final _loadsheddingCtrl = TextEditingController(text: '2 hrs (4-6 PM)');
  bool _generator = true;
  final _genRateCtrl = TextEditingController(text: '500');
  bool _camera = false;
  // Cricket gear
  final _batsCtrl = TextEditingController(text: '4');
  final _ballsCtrl = TextEditingController(text: '6');
  final _tapesCtrl = TextEditingController(text: '3');
  // Badminton gear
  bool _coveredHall = true;
  final _racketsCtrl = TextEditingController(text: '4');
  // Basketball gear
  String _bballFormat = 'Full Court';
  final _bballsCtrl = TextEditingController(text: '3');
  bool _shotClock = false;

  // Step 3: Location Pin (On-Site Gate GPS vs Home Registration Pin)
  bool _capturedAtGate = true;
  final _latCtrl = TextEditingController(text: '31.5546');
  final _lngCtrl = TextEditingController(text: '74.2945');

  // Step 4: Mandatory Payout Account + OTP Verification
  String _payoutType = 'JazzCash';
  final _payoutNoCtrl = TextEditingController();
  final _payoutTitleCtrl = TextEditingController();
  final _payoutOtpCtrl = TextEditingController();
  bool _payoutOtpSent = false;
  bool _payoutVerified = CourtBookApi.instance.payoutOtpVerified;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialVenueName != null) _nameCtrl.text = widget.initialVenueName!;
    if (widget.initialOwnerName != null) _ownerNameCtrl.text = widget.initialOwnerName!;
    if (widget.initialCity != null) _city = widget.initialCity!;
    if (widget.initialSport != null) _sport = widget.initialSport!;
    if (widget.initialCourts != null) _courtsCountCtrl.text = widget.initialCourts!;
    _latCtrl.text = CourtBookApi.instance.userLat.toStringAsFixed(5);
    _lngCtrl.text = CourtBookApi.instance.userLng.toStringAsFixed(5);
  }

  List<String> get _surfaceOptions {
    switch (_sport) {
      case 'Badminton':
        return ['Wooden', 'Synthetic Mat', 'Cement'];
      case 'Basketball':
        return ['Indoor Wooden', 'Outdoor Cement', 'Acrylic'];
      case 'Futsal':
        return ['Astroturf', 'Artificial Grass'];
      default:
        return ['Mat', 'Cement', 'Mud', 'Astroturf', 'Grass'];
    }
  }

  Future<void> _sendPayoutOtp() async {
    if (_payoutNoCtrl.text.trim().length < 8 || _payoutTitleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter Payout Account Number and Account Title first.')),
      );
      return;
    }
    final res = await CourtBookApi.instance.requestPayoutOtp(
      payoutType: _payoutType,
      payoutAccountNo: _payoutNoCtrl.text.trim(),
      payoutTitle: _payoutTitleCtrl.text.trim(),
    );
    if (!mounted) return;
    if (res.ok) {
      setState(() {
        _payoutOtpSent = true;
        _payoutOtpCtrl.text = res.devHint ?? '654321';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payout verification OTP sent (Dev code: ${res.devHint ?? "654321"})')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Failed to request payout OTP')),
      );
    }
  }

  Future<void> _verifyPayoutOtp() async {
    final res = await CourtBookApi.instance.verifyPayoutOtp(_payoutOtpCtrl.text.trim());
    if (!mounted) return;
    if (res.ok) {
      setState(() => _payoutVerified = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payout Account verified by OTP!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Invalid OTP.')),
      );
    }
  }

  Future<void> _submitVenue() async {
    if (!_payoutVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please OTP-verify your Payout Account before submitting.')),
      );
      return;
    }
    setState(() => _submitting = true);

    final sportSpecs = <String, dynamic>{};
    if (_sport.contains('Cricket')) {
      sportSpecs['bats'] = int.tryParse(_batsCtrl.text) ?? 0;
      sportSpecs['balls'] = int.tryParse(_ballsCtrl.text) ?? 0;
      sportSpecs['tapes'] = int.tryParse(_tapesCtrl.text) ?? 0;
    } else if (_sport == 'Badminton') {
      sportSpecs['coveredHall'] = _coveredHall;
      sportSpecs['rackets'] = int.tryParse(_racketsCtrl.text) ?? 0;
    } else if (_sport == 'Basketball') {
      sportSpecs['format'] = _bballFormat;
      sportSpecs['basketballs'] = int.tryParse(_bballsCtrl.text) ?? 0;
      sportSpecs['shotClock'] = _shotClock;
    }

    final res = await CourtBookApi.instance.registerVenue({
      'name': _nameCtrl.text.trim().isEmpty ? 'New Sports Court' : _nameCtrl.text.trim(),
      'ownerName': _ownerNameCtrl.text.trim().isEmpty ? 'Owner' : _ownerNameCtrl.text.trim(),
      'managerName': _managerNameCtrl.text.trim(),
      'managerPhone': _managerPhoneCtrl.text.trim().isEmpty
          ? ''
          : PhoneInputField.formatFull(_managerPhoneCtrl.text.trim()),
      'contactPhone': PhoneInputField.formatFull(_contactCtrl.text.trim()),
      'addressText': _addressCtrl.text.trim().isEmpty ? 'Main Road' : _addressCtrl.text.trim(),
      'areaName': _areaCtrl.text.trim().isEmpty ? 'Gulshan' : _areaCtrl.text.trim(),
      'city': _city,
      'lat': double.tryParse(_latCtrl.text) ?? CourtBookApi.instance.userLat,
      'lng': double.tryParse(_lngCtrl.text) ?? CourtBookApi.instance.userLng,
      'creatorLat': CourtBookApi.instance.userLat,
      'creatorLng': CourtBookApi.instance.userLng,
      'noOfCourts': int.tryParse(_courtsCountCtrl.text) ?? 1,
      'baseHourlyPkr': int.tryParse(_hourlyRateCtrl.text) ?? 2500,
      'sportType': _sport.toLowerCase().replaceAll(' ', '_'),
      'surfaceType': _surface.toLowerCase(),
      'courtLengthFt': double.tryParse(_lenCtrl.text),
      'courtWidthFt': double.tryParse(_widCtrl.text),
      'courtHeightFt': double.tryParse(_heiCtrl.text),
      'hasFloodlights': _floodlights,
      'hasUps': _ups,
      'loadsheddingHours': _loadsheddingCtrl.text.trim(),
      'hasGenerator': _generator,
      'generatorHourlyPkr': _generator ? int.tryParse(_genRateCtrl.text) : null,
      'hasCamera': _camera,
      'sportSpecs': sportSpecs,
    });

    if (!mounted) return;
    setState(() => _submitting = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message)));
    if (res.ok) {
      Navigator.pop(context, true);
    }
  }

  Widget _stepIndicator() {
    return Row(
      children: List.generate(4, (i) {
        return Expanded(
          child: Container(
            height: 5,
            margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
            decoration: BoxDecoration(
              color: i <= _step ? AppColors.primary : AppColors.surface2,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Step 1: Venue & Management Info',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const Text('Fields marked * are mandatory',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const SizedBox(height: 14),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Venue / Indoor Name *')),
            const SizedBox(height: 10),
            TextField(controller: _ownerNameCtrl, decoration: const InputDecoration(labelText: 'Owner Full Name *')),
            const SizedBox(height: 10),
            PhoneInputField(
              controller: _contactCtrl,
              label: 'Contact / WhatsApp Phone *',
              hintText: '3001234567',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _courtsCountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'No. of Courts *'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _hourlyRateCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Hourly Rate (PKR) *'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _city,
              dropdownColor: AppColors.surface,
              decoration: const InputDecoration(labelText: 'City *'),
              items: const ['Lahore', 'Karachi', 'Islamabad', 'Rawalpindi', 'Faisalabad', 'Multan']
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _city = v ?? 'Lahore'),
            ),
            const SizedBox(height: 10),
            TextField(controller: _areaCtrl, decoration: const InputDecoration(labelText: 'Area / Mohalla *')),
            const SizedBox(height: 10),
            TextField(controller: _addressCtrl, decoration: const InputDecoration(labelText: 'Full Address *')),
            const SizedBox(height: 14),
            const Text('Optional: Site Manager (For Multi-Device Ground Management)',
                style: TextStyle(color: AppColors.lime, fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            TextField(controller: _managerNameCtrl, decoration: const InputDecoration(labelText: 'Manager Name (Optional)')),
            const SizedBox(height: 10),
            PhoneInputField(
              controller: _managerPhoneCtrl,
              label: 'Manager Phone (Optional)',
              hintText: '3011234567',
            ),
          ],
        );

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Step 2: Sport Specs & Utilities',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            const Text('Sport *', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: ['Indoor Cricket', 'Outdoor Cricket', 'Badminton', 'Basketball', 'Futsal'].map((s) {
                final sel = _sport == s;
                return ChoiceChip(
                  label: Text(s),
                  selected: sel,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surface2,
                  labelStyle: TextStyle(
                    color: sel ? AppColors.background : Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) {
                    setState(() {
                      _sport = s;
                      _surface = _surfaceOptions.first;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            const Text('Pitch / Surface Type *', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: _surfaceOptions.map((surf) {
                final sel = _surface == surf;
                return ChoiceChip(
                  label: Text(surf),
                  selected: sel,
                  selectedColor: AppColors.lime,
                  backgroundColor: AppColors.surface2,
                  labelStyle: TextStyle(
                    color: sel ? AppColors.background : Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _surface = surf),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            const Text('Optional Court Dimensions (ft)', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(child: TextField(controller: _lenCtrl, decoration: const InputDecoration(labelText: 'Length'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _widCtrl, decoration: const InputDecoration(labelText: 'Width'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _heiCtrl, decoration: const InputDecoration(labelText: 'Height'))),
              ],
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Floodlights'),
              activeThumbColor: AppColors.primary,
              value: _floodlights,
              onChanged: (v) => setState(() => _floodlights = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('UPS Backup'),
              activeThumbColor: AppColors.primary,
              value: _ups,
              onChanged: (v) => setState(() => _ups = v),
            ),
            TextField(
              controller: _loadsheddingCtrl,
              decoration: const InputDecoration(labelText: 'Load-Shedding Hours (Optional)'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Generator Service During Load-Shedding'),
              activeThumbColor: AppColors.amber,
              value: _generator,
              onChanged: (v) => setState(() => _generator = v),
            ),
            if (_generator)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: _genRateCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Extra Generator Pricing (PKR/hr)'),
                ),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('CCTV / Match Recording Camera'),
              activeThumbColor: AppColors.primary,
              value: _camera,
              onChanged: (v) => setState(() => _camera = v),
            ),
            const Divider(height: 24),
            Text('Optional $_sport Gear & Accessories',
                style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (_sport.contains('Cricket'))
              Row(
                children: [
                  Expanded(child: TextField(controller: _batsCtrl, decoration: const InputDecoration(labelText: 'Bats'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: _ballsCtrl, decoration: const InputDecoration(labelText: 'Balls'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: _tapesCtrl, decoration: const InputDecoration(labelText: 'Tapes'))),
                ],
              )
            else if (_sport == 'Badminton') ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Covered Wind-Free Hall *'),
                value: _coveredHall,
                onChanged: (v) => setState(() => _coveredHall = v),
              ),
              TextField(controller: _racketsCtrl, decoration: const InputDecoration(labelText: 'Rackets Provided (Optional)')),
            ] else if (_sport == 'Basketball') ...[
              DropdownButtonFormField<String>(
                initialValue: _bballFormat,
                dropdownColor: AppColors.surface,
                decoration: const InputDecoration(labelText: 'Court Format *'),
                items: const ['Full Court', '3x3 Half Court']
                    .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                    .toList(),
                onChanged: (v) => setState(() => _bballFormat = v ?? 'Full Court'),
              ),
              const SizedBox(height: 8),
              TextField(controller: _bballsCtrl, decoration: const InputDecoration(labelText: 'Basketballs Provided')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Shot Clock Available'),
                value: _shotClock,
                onChanged: (v) => setState(() => _shotClock = v),
              ),
            ],
          ],
        );

      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Step 3: Exact Venue GPS Pin',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primary),
              ),
              child: const Text(
                'Owner Tip: Standing at the court gate? Tap "Capture Gate GPS" for 5-meter accuracy. '
                'Registering from home? Enter coordinates or drag pin — Web Admin will verify it on satellite map.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.4),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Text('At Court Gate'),
                    selected: _capturedAtGate,
                    selectedColor: AppColors.primary,
                    onSelected: (_) => setState(() => _capturedAtGate = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Pin From Home'),
                    selected: !_capturedAtGate,
                    selectedColor: AppColors.amber,
                    onSelected: (_) => setState(() => _capturedAtGate = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: TextField(controller: _latCtrl, decoration: const InputDecoration(labelText: 'Latitude *'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: _lngCtrl, decoration: const InputDecoration(labelText: 'Longitude *'))),
              ],
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.surface2, foregroundColor: AppColors.lime),
              onPressed: () async {
                try {
                  final pos = await Geolocator.getCurrentPosition(
                    locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
                  );
                  if (!mounted) return;
                  setState(() {
                    _latCtrl.text = pos.latitude.toStringAsFixed(5);
                    _lngCtrl.text = pos.longitude.toStringAsFixed(5);
                    CourtBookApi.instance.userLat = pos.latitude;
                    CourtBookApi.instance.userLng = pos.longitude;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Live Gate GPS locked: ${_latCtrl.text}, ${_lngCtrl.text} (~${pos.accuracy.toInt()}m)',
                      ),
                    ),
                  );
                } catch (_) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Turn on Mobile Location to capture live Gate GPS.')),
                  );
                }
              },
              icon: const Icon(Icons.my_location_rounded),
              label: const Text('Capture Current Gate GPS'),
            ),
          ],
        );

      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Step 4: Mandatory Payout Account & OTP',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text(
              'Required so players can tap "Pay Fee" and send court fees directly to your verified account.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: ['JazzCash', 'Easypaisa', 'Raast', 'Bank'].map((m) {
                final sel = _payoutType == m;
                return ChoiceChip(
                  label: Text(m),
                  selected: sel,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surface2,
                  labelStyle: TextStyle(
                    color: sel ? AppColors.background : Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _payoutType = m),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _payoutNoCtrl,
              decoration: InputDecoration(labelText: '$_payoutType Account / IBAN Number *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _payoutTitleCtrl,
              decoration: const InputDecoration(labelText: 'Account Title (Matches Owner CNIC) *'),
            ),
            const SizedBox(height: 14),
            if (!_payoutVerified) ...[
              if (!_payoutOtpSent)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.blue, foregroundColor: Colors.white),
                  onPressed: _sendPayoutOtp,
                  child: const Text('Send Payout Verification OTP'),
                )
              else ...[
                TextField(
                  controller: _payoutOtpCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(labelText: 'Enter 6-Digit Payout OTP (Dev: 654321)'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.blue, foregroundColor: Colors.white),
                  onPressed: _verifyPayoutOtp,
                  child: const Text('Verify Payout Account OTP'),
                ),
              ],
            ] else
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.verified_rounded, color: AppColors.primary),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Payout Account OTP Verified! Ready to submit (100% Free Listing).',
                        style: TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Register Court (Step ${_step + 1}/4)')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _stepIndicator(),
          const SizedBox(height: 18),
          _buildStepContent(),
          const SizedBox(height: 24),
          Row(
            children: [
              if (_step > 0) ...[
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () => setState(() => _step--),
                    child: const Text('Back'),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _submitting
                      ? null
                      : () {
                          if (_step < 3) {
                            setState(() => _step++);
                          } else {
                            _submitVenue();
                          }
                        },
                  child: Text(_step < 3 ? 'Next Step' : (_submitting ? 'Submitting...' : 'Submit Court (FREE)')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
