import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'main.dart';
import 'model.dart';
import 'store.dart';

const defaultPin = LatLng(33.6949, 73.0659);

class ReportForm extends StatefulWidget {
  const ReportForm(this.member, this.store, {super.key});
  final Member member;
  final ReportStore store;
  @override
  State<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<ReportForm> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController();
  final notes = TextEditingController();
  final area = TextEditingController();
  final reference = TextEditingController();
  final picker = ImagePicker();
  String type = wasteTypes.first;
  String photo = '';
  LatLng? point;
  bool busy = false;
  bool get demo => widget.store is DemoStore;
  bool get paid => widget.member.role == Role.business;

  @override
  void dispose() {
    title.dispose();
    notes.dispose();
    area.dispose();
    reference.dispose();
    super.dispose();
  }

  Future<void> choosePhoto() async {
    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take photo'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pick from gallery'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            if (demo)
              ListTile(
                leading: const Icon(Icons.image_outlined),
                title: const Text('Use sample photo'),
                onTap: () => Navigator.pop(ctx, 'sample'),
              ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    if (source == 'sample') {
      setState(() => photo = 'asset:$heroAsset');
      return;
    }
    try {
      final picked = await picker.pickImage(
        source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 850,
        maxHeight: 850,
        imageQuality: 66,
        requestFullMetadata: false,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 300000) {
        toast(context, 'This image is too large. Try a smaller photo.');
        return;
      }
      setState(() => photo = base64Encode(bytes));
    } catch (_) {
      if (mounted) toast(context, 'Could not open the camera or gallery.');
    }
  }

  Future<void> submit() async {
    final valid = form.currentState!.validate();
    if (!valid || photo.isEmpty || point == null) {
      toast(context, 'Complete the report, including a photo and location.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    final ticket = ticketCode();
    try {
      await widget.store.submit(
        widget.member,
        newReport(
          ticket: ticket,
          owner: widget.member.id,
          title: title.text.trim(),
          type: type,
          notes: notes.text.trim(),
          area: area.text.trim(),
          lat: point!.latitude,
          lng: point!.longitude,
          photo: photo,
          paid: paid,
          paymentRef: reference.text.trim(),
          created: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      if (mounted) Navigator.pop(context, ticket);
    } catch (error) {
      if (mounted) toast(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(paid ? 'Book a pickup' : 'New report', style: titleStyle(23)),
    ),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 25),
        children: [
          Text(
            paid ? 'Commercial pickup' : 'Report waste',
            style: titleStyle(34),
          ),
          const SizedBox(height: 7),
          Text(
            paid
                ? 'Enter the waste details and your payment reference.'
                : 'Add a photo and pin the exact pickup spot.',
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: busy ? null : choosePhoto,
            borderRadius: BorderRadius.circular(20),
            child: Surface(
              padding: EdgeInsets.zero,
              child: photo.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        children: [
                          const IconTile(Icons.add_a_photo_outlined),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Add waste photo',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: ink,
                                  ),
                                ),
                                Text(
                                  'Take a photo or pick one from your gallery',
                                  style: TextStyle(fontSize: 11, color: muted),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.add, color: forest),
                        ],
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(19),
                      child: Stack(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 144,
                            child: reportPhoto(photo),
                          ),
                          const Positioned(
                            bottom: 10,
                            right: 10,
                            child: Pill('Change photo', ink, Colors.white),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 13),
          TextFormField(
            controller: title,
            enabled: !busy,
            maxLength: 70,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Short title',
              hintText: 'e.g. Bottles near the bus stop',
            ),
            validator: (s) => (s ?? '').trim().length < 4
                ? 'Enter at least 4 characters.'
                : null,
          ),
          DropdownButtonFormField<String>(
            initialValue: type,
            decoration: const InputDecoration(labelText: 'Waste type'),
            items: [
              for (final item in wasteTypes)
                DropdownMenuItem(value: item, child: Text(item)),
            ],
            onChanged: busy ? null : (value) => setState(() => type = value!),
          ),
          const SizedBox(height: 11),
          TextFormField(
            controller: notes,
            enabled: !busy,
            maxLength: 360,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Pickup notes',
              hintText: 'Describe the amount or nearby landmarks',
            ),
            validator: (s) => (s ?? '').trim().length < 5
                ? 'Enter at least 5 characters.'
                : null,
          ),
          TextFormField(
            controller: area,
            enabled: !busy,
            maxLength: 90,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Area or landmark',
              prefixIcon: Icon(Icons.place_outlined),
            ),
            validator: (s) => (s ?? '').trim().length < 3
                ? 'Enter a nearby area or landmark.'
                : null,
          ),
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () async {
                    final pin = await openPage<LatLng>(
                      context,
                      MapPage(initial: point, editable: true),
                    );
                    if (pin != null && mounted) setState(() => point = pin);
                  },
            icon: const Icon(Icons.map_outlined),
            label: Text(
              point == null
                  ? 'Choose location on map'
                  : 'Pin saved  ${coords(point!)}',
            ),
          ),
          if (paid) ...[
            const SizedBox(height: 13),
            Surface(
              color: const Color(0xffeaf2d9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Manual payment', style: titleStyle(20)),
                  const SizedBox(height: 5),
                  const Text(
                    'Pickup fee: PKR 1,500. Arrange payment with the service team, then enter the receipt or bank transfer reference.',
                    style: TextStyle(color: muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 11),
            TextFormField(
              controller: reference,
              enabled: !busy,
              maxLength: 50,
              decoration: const InputDecoration(labelText: 'Payment reference'),
              validator: (s) => (s ?? '').trim().length < 4
                  ? 'Enter a receipt or transfer reference.'
                  : null,
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: busy ? null : submit,
            icon: const Icon(Icons.send_outlined),
            label: Text(
              busy
                  ? 'Submitting…'
                  : paid
                  ? 'Submit pickup request'
                  : 'Submit report',
            ),
          ),
        ],
      ),
    ),
  );
}

String coords(LatLng point) =>
    '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';

class MapPage extends StatefulWidget {
  const MapPage({super.key, this.initial, required this.editable});
  final LatLng? initial;
  final bool editable;
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final controller = MapController();
  late LatLng point = widget.initial ?? defaultPin;
  bool locating = false;

  Future<void> gps() async {
    setState(() => locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const WorkflowError(
          'Turn on location services or place the pin manually.',
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const WorkflowError(
          'Location permission is off. Place the pin manually or allow location in Settings.',
        );
      }
      final result = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (!mounted) return;
      setState(() => point = LatLng(result.latitude, result.longitude));
      controller.move(point, 16);
    } on TimeoutException {
      if (mounted) {
        toast(context, 'No GPS fix yet. Try again or place the pin manually.');
      }
    } catch (error) {
      if (mounted) toast(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> openMaps() async {
    final url = Uri.https('www.openstreetmap.org', '/', {
      'mlat': '${point.latitude}',
      'mlon': '${point.longitude}',
    }).replace(fragment: 'map=16/${point.latitude}/${point.longitude}');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication) &&
        mounted) {
      toast(context, 'Could not open maps.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.editable ? 'Pickup location' : 'Report location',
        style: titleStyle(23),
      ),
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: FlutterMap(
              mapController: controller,
              options: MapOptions(
                initialCenter: point,
                initialZoom: 15,
                minZoom: 3,
                maxZoom: 19,
                cameraConstraint: CameraConstraint.containLatitude(),
                onTap: widget.editable
                    ? (_, location) => setState(() => point = location)
                    : null,
                backgroundColor: const Color(0xffe2eadc),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'dev.revibe.revibe',
                  maxNativeZoom: 19,
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: point,
                      width: 50,
                      height: 50,
                      alignment: Alignment.topCenter,
                      child: const Icon(
                        Icons.location_on,
                        size: 49,
                        color: forest,
                      ),
                    ),
                  ],
                ),
                SimpleAttributionLayer.singleLink(
                  text: '© OpenStreetMap contributors',
                  backgroundColor: paper,
                  onTap: () => launchUrl(
                    Uri.parse('https://www.openstreetmap.org/copyright'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(coords(point), style: titleStyle(20)),
                const SizedBox(height: 4),
                Text(
                  widget.editable
                      ? 'Tap the map to move the pin. Map tiles need internet.'
                      : 'Coordinates saved with this report.',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
                const SizedBox(height: 11),
                if (widget.editable)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: locating ? null : gps,
                          child: Text(locating ? 'Locating…' : 'Use my GPS'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          onPressed: locating
                              ? null
                              : () => Navigator.pop(context, point),
                          child: const Text('Use this pin'),
                        ),
                      ),
                    ],
                  )
                else
                  FilledButton.icon(
                    onPressed: openMaps,
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('Open in maps'),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class ReportDetail extends StatefulWidget {
  const ReportDetail(this.member, this.store, this.id, {super.key});
  final Member member;
  final ReportStore store;
  final String id;
  @override
  State<ReportDetail> createState() => _ReportDetailState();
}

class _ReportDetailState extends State<ReportDetail> {
  late final Stream<List<WasteReport>> stream = widget.store.watch(
    widget.member,
  );
  bool busy = false;

  Future<void> save(
    WasteReport report,
    ReportAction action,
    String message,
  ) async {
    setState(() => busy = true);
    try {
      await widget.store.update(widget.member, report, action);
      if (mounted) toast(context, message);
    } catch (error) {
      if (mounted) toast(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> verify(WasteReport report) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verify this payment?'),
        content: Text(
          'Confirm that reference ${report.paymentRef} matches a received payment of PKR 1,500.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm payment'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await save(
        report,
        const ReportAction(ActionKind.verify),
        'Payment verified.',
      );
    }
  }

  Future<void> assign(WasteReport report) async {
    setState(() => busy = true);
    try {
      final members = await widget.store.crews();
      if (!mounted) return;
      if (members.isEmpty) {
        toast(context, 'There are no collector accounts yet.');
        return;
      }
      final crew = await showModalBottomSheet<Member>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(19, 0, 19, 12),
                child: Text('Assign a collector', style: titleStyle(24)),
              ),
              for (final member in members)
                ListTile(
                  leading: const IconTile(Icons.local_shipping_outlined),
                  title: Text(member.name),
                  subtitle: Text(member.email),
                  onTap: () => Navigator.pop(ctx, member),
                ),
            ],
          ),
        ),
      );
      if (crew != null && mounted) {
        await save(
          report,
          ReportAction(ActionKind.assign, crew: crew),
          'Assigned to ${crew.name}.',
        );
      }
    } catch (error) {
      if (mounted) toast(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> collect(WasteReport report) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Complete this pickup?'),
        content: const Text(
          'Confirm that the waste has been collected and is ready for the facility.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm collection'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await save(
        report,
        const ReportAction(ActionKind.collect),
        'Collection recorded.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Report details', style: titleStyle(23))),
    body: StreamBuilder<List<WasteReport>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(errorMessage(snapshot.error!)));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final report = snapshot.data!
            .where((item) => item.id == widget.id)
            .firstOrNull;
        if (report == null) {
          return const Center(
            child: Text('This report is no longer available.'),
          );
        }
        return content(report);
      },
    ),
  );

  Widget content(WasteReport report) {
    final role = widget.member.role;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
      children: [
        Row(
          children: [
            Text(report.shortId, style: labelStyle()),
            const Spacer(),
            StagePill(report.stage),
          ],
        ),
        const SizedBox(height: 7),
        Text(report.title, style: titleStyle(32)),
        const SizedBox(height: 7),
        Text(
          '${report.type}  /  ${report.paid ? "Paid pickup" : "Free pickup"}',
          style: const TextStyle(color: muted),
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(height: 153, child: reportPhoto(report.photo)),
        ),
        const SizedBox(height: 10),
        Surface(
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: const IconTile(Icons.place_outlined),
            title: Text(
              report.area,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              coords(LatLng(report.lat, report.lng)),
              style: const TextStyle(fontSize: 12, color: muted),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => openPage(
              context,
              MapPage(initial: LatLng(report.lat, report.lng), editable: false),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(report.notes, style: const TextStyle(color: ink, height: 1.4)),
        if (report.paid && (role == Role.admin || role == Role.business)) ...[
          const SizedBox(height: 12),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Payment', style: titleStyle(20))),
                    Pill(
                      report.verified ? 'Verified' : 'Awaiting verification',
                      forest,
                      const Color(0xffe9f1e0),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'PKR 1,500  /  ${report.paymentRef}',
                  style: const TextStyle(color: muted),
                ),
              ],
            ),
          ),
        ],
        if (role == Role.admin && report.stage == Stage.submitted) ...[
          const SizedBox(height: 11),
          if (report.paid && !report.verified)
            FilledButton.icon(
              onPressed: busy ? null : () => verify(report),
              icon: const Icon(Icons.verified_outlined),
              label: const Text('Verify payment'),
            )
          else
            FilledButton.icon(
              onPressed: busy ? null : () => assign(report),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Assign collector'),
            ),
        ],
        if (role == Role.collector && report.stage == Stage.assigned) ...[
          const SizedBox(height: 11),
          FilledButton.icon(
            onPressed: busy ? null : () => collect(report),
            icon: const Icon(Icons.task_alt_rounded),
            label: const Text('Mark as collected'),
          ),
        ],
        if (role == Role.plant && report.stage == Stage.collected) ...[
          const SizedBox(height: 11),
          FilledButton.icon(
            onPressed: busy
                ? null
                : () async {
                    final action = await openPage<ReportAction>(
                      context,
                      const MaterialForm(),
                    );
                    if (action != null && mounted) {
                      await save(report, action, 'Material record saved.');
                    }
                  },
            icon: const Icon(Icons.recycling_rounded),
            label: const Text('Record material'),
          ),
        ],
        if (report.stage == Stage.recycled) ...[
          const SizedBox(height: 11),
          Surface(
            color: const Color(0xffeaf2d9),
            child: Row(
              children: [
                const IconTile(Icons.recycling_rounded),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${report.material}  /  ${report.kg.toStringAsFixed(1)} kg',
                        style: titleStyle(20),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        report.destination,
                        style: const TextStyle(color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text('Progress timeline', style: titleStyle(22)),
        const SizedBox(height: 9),
        Surface(
          child: Column(
            children: [
              for (final (stage, date) in [
                (Stage.submitted, report.data['created']),
                (Stage.assigned, report.data['assignedAt']),
                (Stage.collected, report.data['collectedAt']),
                (Stage.recycled, report.data['processedAt']),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        date == null
                            ? Icons.radio_button_unchecked
                            : Icons.check_circle_rounded,
                        color: date == null ? muted : forest,
                        size: 18,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          stage == Stage.assigned &&
                                  report.collectorName.isNotEmpty
                              ? 'Assigned to ${report.collectorName}'
                              : stage.label,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: date == null ? muted : ink,
                          ),
                        ),
                      ),
                      if (date is int)
                        Text(
                          MaterialLocalizations.of(context).formatShortDate(
                            DateTime.fromMillisecondsSinceEpoch(date),
                          ),
                          style: const TextStyle(color: muted, fontSize: 11),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class MaterialForm extends StatefulWidget {
  const MaterialForm({super.key});
  @override
  State<MaterialForm> createState() => _MaterialFormState();
}

class _MaterialFormState extends State<MaterialForm> {
  final form = GlobalKey<FormState>();
  final weight = TextEditingController();
  final destination = TextEditingController();
  String material = plantMaterials.first;

  @override
  void dispose() {
    weight.dispose();
    destination.dispose();
    super.dispose();
  }

  double? get kg => double.tryParse(weight.text.trim().replaceAll(',', '.'));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Record material', style: titleStyle(23))),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(19),
        children: [
          Text('Log delivered waste', style: titleStyle(32)),
          const SizedBox(height: 9),
          const Text(
            'Record the sorted material, its weight and where it will go.',
            style: TextStyle(color: muted),
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: material,
            decoration: const InputDecoration(labelText: 'Material category'),
            items: [
              for (final item in plantMaterials)
                DropdownMenuItem(value: item, child: Text(item)),
            ],
            onChanged: (value) => setState(() => material = value!),
          ),
          const SizedBox(height: 11),
          TextFormField(
            controller: weight,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Weight',
              suffixText: 'kg',
            ),
            validator: (_) =>
                (kg == null || !kg!.isFinite || kg! <= 0 || kg! > 100000)
                ? 'Enter a weight between 0 and 100,000 kg.'
                : null,
          ),
          const SizedBox(height: 11),
          TextFormField(
            controller: destination,
            maxLength: 100,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Processing note',
              hintText: 'e.g. Sent to paper sorting line',
            ),
            validator: (s) =>
                (s ?? '').trim().isEmpty ? 'Enter the processing note.' : null,
          ),
          const SizedBox(height: 9),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(
                  context,
                  ReportAction(
                    ActionKind.process,
                    material: material,
                    kg: kg!,
                    destination: destination.text,
                  ),
                );
              }
            },
            child: const Text('Save material record'),
          ),
        ],
      ),
    ),
  );
}
