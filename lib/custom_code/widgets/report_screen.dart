// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart';
import 'package:flutter/material.dart' hide RepeatMode;
import '/data/e555_contrast.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!
import '/app_state.dart';
import '/data/e555_database.dart';
import '/data/e555_preferences.dart';
import '/data/e555_item_label.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:file_picker/file_picker.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key,this.width,this.height});
  final double? width;
  final double? height;
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}
class _ReportScreenState extends State<ReportScreen> {
  static Color get yellow => E555Contrast.background;
  static Color get green => E555Contrast.green;
  static Color get brown => E555Contrast.brown;
  static Color get red => E555Contrast.red;
  List<Map<String,dynamic>> records = [];
  String period = 'Harian';
  bool loading = true, failed = false, exporting = false;
  int version = 0;
  @override
  void initState() { super.initState(); FFAppState().addListener(load); load(); }
  @override
  void dispose() { FFAppState().removeListener(load); super.dispose(); }
  Future<void> load() async {
    if (!mounted) return;
    final token = ++version;
    setState(() { loading = true; failed = false; });
    try {
      final data = await E555Database.instance.getTransactions();
      if (!mounted || token != version) return;
      setState(() { records = data; loading = false; });
    } catch (e) {
      debugPrint('Report load error: $e');
      if (!mounted || token != version) return;
      setState(() { loading = false; failed = true; });
    }
  }
  List<DateTime> range(String p) {
    final n = DateTime.now();
    final d = DateTime(n.year,n.month,n.day);
    if (p == 'Bulanan') return [DateTime(n.year,n.month),DateTime(n.year,n.month+1)];
    if (p == 'Mingguan') { final start = DateTime(d.year,d.month,d.day-d.weekday+1); return [start,DateTime(start.year,start.month,start.day+7)]; }
    return [d,DateTime(d.year,d.month,d.day+1)];
  }
  List<Map<String,dynamic>> visible(List<DateTime> dates) => records.where((r) { final d = (r['date'] as DateTime).toLocal(); return !d.isBefore(dates[0]) && d.isBefore(dates[1]); }).toList();
  List<DateTime> previousRange(List<DateTime> current) {
    final start = current[0];
    final previous = period == 'Bulanan' ? DateTime(start.year,start.month-1) : DateTime(start.year,start.month,start.day-(period == 'Mingguan' ? 7 : 1));
    return [previous,start];
  }
  int total(Iterable<Map<String,dynamic>> rows) => rows.fold<int>(0,(sum,r) => sum+e555Cents(r));
  String dateText(DateTime d) => '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year}';
  String fileDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
  Widget text(String value,{double size=15,bool bold=false,Color? color}) => Text(value,style: TextStyle(fontSize:size,fontWeight:bold?FontWeight.bold:FontWeight.normal,color:color ?? E555Contrast.text));
  Widget card(Widget child) => Container(width: double.infinity,padding: const EdgeInsets.all(12),decoration: BoxDecoration(color: E555Contrast.surface,borderRadius: BorderRadius.circular(13),border: Border.all(color:E555Contrast.muted),boxShadow: const [BoxShadow(color:Color(0x22000000),blurRadius:2,offset:Offset(0,2))]),child: child);
  Widget moneyText(String value,{double size=18,Color? color}) => FittedBox(fit: BoxFit.scaleDown,child: text(value,size:size,bold:true,color:color ?? E555Contrast.text));
  Widget amountCard(String label,int cents,int count,bool sale) => card(Column(children:[text(label,size:14),moneyText('${sale?'+':'-'}${e555Money(cents)}',size:20),const SizedBox(height:5),text('$count transaksi',size:12)]));
  Widget bar(String label,int cents,int all) {
    final ratio=all==0?0.0:(cents/all).clamp(0.0,1.0).toDouble();
    return Column(children:[Row(children:[Expanded(child:text(label)),text('${e555Money(cents)} (${(ratio*100).round()}%)',size:13)]),const SizedBox(height:4),ClipRRect(borderRadius: BorderRadius.circular(9),child:LinearProgressIndicator(value:ratio,minHeight:9,color:green,backgroundColor:E555Contrast.resolve(Colors.black26, const Color(0xFFD0D0D0), const Color(0xFF484848)))),const SizedBox(height:7)]);
  }
  Widget group(String label,List<Map<String,dynamic>> rows,bool sale) {
    final items=e555GroupItems(rows), color=sale?green:brown;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch,children:[
      Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:sale?E555Contrast.resolve(const Color(0xFFB5D5B8), const Color(0xFFD5E8D7), const Color(0xFF193E2B)):E555Contrast.resolve(const Color(0xFFF1D481), const Color(0xFFEEDFAF), const Color(0xFF45351D)),borderRadius:BorderRadius.circular(8)),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        text(label,bold:true),const SizedBox(height:5),Row(children:[Expanded(flex:4,child:text('Nama Barang',size:12)),Expanded(flex:2,child:Center(child:text('Kuantiti',size:12))),Expanded(flex:3,child:Align(alignment:Alignment.centerRight,child:text('Jumlah',size:12)))]), Divider(height:7,color:E555Contrast.muted),
        if(items.isEmpty) text('Tiada rekod',size:13),
        for(final i in items) Padding(padding:const EdgeInsets.symmetric(vertical:3),child:Row(children:[Expanded(flex:4,child:text(i.name,size:14,bold:true)),Expanded(flex:2,child:Center(child:text('${i.quantity}x',size:13))),Expanded(flex:3,child:Align(alignment:Alignment.centerRight,child:FittedBox(fit:BoxFit.scaleDown,child:text('${sale?'+':'-'}${e555Money(i.cents)}',size:14,color:E555Contrast.text))))])),
      ])),
      Padding(padding:const EdgeInsets.symmetric(horizontal:4,vertical:6),child:Row(children:[Expanded(child:text(sale?'Jumlah Jualan':'Jumlah Modal',bold:true)),moneyText('${sale?'+':'-'}${e555Money(total(rows))}',size:16,color:color)])),
    ]);
  }
  Future<void> exportPdf() async {
    if(exporting||loading||failed)return;
    setState(()=>exporting=true);
    try {
      final selected=period, dates=range(period), data=visible(dates);
      final profileName=E555Preferences.instance.pdfUserName;
      final sales=data.where((r)=>r['type']=='Jualan').toList(), costs=data.where((r)=>r['type']=='Modal').toList();
      final income=total(sales), modal=total(costs), profit=income-modal;
      final cash=total(sales.where((r)=>r['payment']=='Tunai')), qr=total(sales.where((r)=>r['payment']=='QR'));
      final end=DateTime(dates[1].year,dates[1].month,dates[1].day-1);
      final pdf=pw.Document(), pdfYellow=PdfColor.fromInt(0xFFFFE655);
      pw.Widget heading(String s)=>pw.Padding(padding:const pw.EdgeInsets.only(top:8,bottom:4),child:pw.Text(s,style:pw.TextStyle(fontSize:12,fontWeight:pw.FontWeight.bold)));
      pw.Widget table(List<String> headers,List<List<String>> data)=>pw.TableHelper.fromTextArray(headers:headers,data:data,headerDecoration:pw.BoxDecoration(color:pdfYellow),headerStyle:pw.TextStyle(fontWeight:pw.FontWeight.bold,fontSize:10),cellStyle:const pw.TextStyle(fontSize:9),cellPadding:const pw.EdgeInsets.all(4),border:pw.TableBorder.all(color:PdfColors.grey400,width:0.5));
      List<List<String>> summary(List<Map<String,dynamic>> rows)=>e555GroupItems(rows).map((i)=>[i.name,'${i.quantity}x',e555Money(i.cents)]).toList();
      pdf.addPage(pw.MultiPage(pageFormat:PdfPageFormat.a4,margin:const pw.EdgeInsets.all(28),maxPages:1000,
        header:(ctx)=>pw.Container(width:double.infinity,padding:const pw.EdgeInsets.all(10),margin:const pw.EdgeInsets.only(bottom:8),color:pdfYellow,child:pw.Column(children:[pw.Text('E-555',style:pw.TextStyle(fontSize:26,fontWeight:pw.FontWeight.bold)),pw.Text('LAPORAN KEWANGAN',style:pw.TextStyle(fontWeight:pw.FontWeight.bold)),pw.Text('Laporan $selected')])),
        footer:(ctx)=>pw.Column(children:[pw.Divider(),pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,children:[pw.Text('Dijana secara automatik oleh E-555',style:const pw.TextStyle(fontSize:9)),pw.Text('Halaman ${ctx.pageNumber} / ${ctx.pagesCount}',style:const pw.TextStyle(fontSize:9))])]),
        build:(ctx)=>[
          if(profileName != null) pw.Text('Nama Pengguna: $profileName'),pw.Text('Tempoh: ${dateText(dates[0])} - ${dateText(end)}'),pw.Text('Tarikh Dijana: ${dateText(DateTime.now())}'),pw.Text('Bilangan Transaksi: ${data.length}'),
          heading('RINGKASAN KEWANGAN'),table(['Jumlah Jualan','Jumlah Modal','Untung Bersih'],[[e555Money(income),e555Money(modal),e555Money(profit)]]),
          heading('PECAHAN BAYARAN JUALAN'),pw.Text('Tunai: ${e555Money(cash)}'),pw.Text('QR: ${e555Money(qr)}'),
          heading('BARANG DIJUAL / JUALAN'),if(sales.isEmpty)pw.Text('Tiada rekod')else table(['Nama Barang','Kuantiti','Jumlah'],summary(sales)),pw.Text('Jumlah Jualan: ${e555Money(income)}'),
          heading('STOK MASUK / MODAL'),if(costs.isEmpty)pw.Text('Tiada rekod')else table(['Nama Barang','Kuantiti','Jumlah'],summary(costs)),pw.Text('Jumlah Modal: ${e555Money(modal)}'),
          heading('BUTIRAN TRANSAKSI'),if(data.isEmpty)pw.Text('Tiada transaksi dalam tempoh ini.')else table(['Tarikh','Barang','Kuantiti','Jenis','Bayaran','Jumlah'],data.map((r){final i=E555ItemLabel.fromRecord(r);return [dateText((r['date'] as DateTime).toLocal()),i.name,'${i.quantity}x',r['type'].toString(),r['payment'].toString(),e555Money(e555Cents(r))];}).toList()),
        ]));
      final bytes=await pdf.save(); if(!mounted)return;
      final saved=await FilePicker.saveFile(fileName:'E555_Laporan_${selected}_${fileDate(dates[0])}.pdf',bytes:bytes,mimeType:'application/pdf',dialogTitle:'Simpan Laporan E-555');
      if(!mounted)return;
      debugPrint('E-555 PDF ${saved==null?'export cancelled':'saved successfully: $saved'}');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(saved==null?'Penyimpanan PDF dibatalkan.':'Laporan PDF berjaya disimpan.'),backgroundColor:saved==null?(E555Contrast.dark ? const Color(0xFF404040) : Colors.black87):E555Contrast.greenFill));
    }catch(e){debugPrint('E-555 PDF export error: $e');if(mounted)ScaffoldMessenger.of(context).showSnackBar( SnackBar(content:Text('Gagal menyimpan PDF. Sila cuba lagi.'),backgroundColor:red));}
    finally{if(mounted)setState(()=>exporting=false);}
  }
  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Rebuild when high contrast changes.
    final data=visible(range(period)), sales=data.where((r)=>r['type']=='Jualan').toList(), costs=data.where((r)=>r['type']=='Modal').toList();
    final income=total(sales),modal=total(costs),profit=income-modal,cash=total(sales.where((r)=>r['payment']=='Tunai')),qr=total(sales.where((r)=>r['payment']=='QR'));
    final prior = visible(previousRange(range(period)));
    final priorProfit = total(prior.where((r)=>r['type']=='Jualan'))-total(prior.where((r)=>r['type']=='Modal'));
    final change = priorProfit > 0 ? (profit-priorProfit)*100/priorProfit : null;
    final previousLabel = period == 'Bulanan' ? 'bulan lalu' : period == 'Mingguan' ? 'minggu lalu' : 'semalam';
    return Container(width:widget.width??double.infinity,height:widget.height??double.infinity,color:yellow,child:Column(children:[
      Expanded(child:RefreshIndicator(onRefresh:load,color:green,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.fromLTRB(14,14,14,14),children:[
        text('Laporan',size:26,bold:true),const SizedBox(height:9),
        Row(children:['Harian','Mingguan','Bulanan'].map((p)=>Expanded(child:Material(color:Colors.transparent,child:InkWell(onTap:exporting?null:()=>setState(()=>period=p),child:Container(padding:const EdgeInsets.symmetric(vertical:12),decoration:BoxDecoration(border:Border(bottom:BorderSide(color:period==p?green:Colors.transparent,width:3))),child:Text(p,textAlign:TextAlign.center,style:TextStyle(fontSize:16,fontWeight:FontWeight.bold,color:period==p?green:E555Contrast.text))))))).toList()),
        const SizedBox(height:10),if(loading) Center(child:CircularProgressIndicator(color:green))else if(failed)card(Column(children:[text('Gagal memuatkan laporan.'),TextButton(onPressed:load,child:const Text('CUBA LAGI'))]))else ...[
          card(Column(children:[text('Untung Bersih',size:18),moneyText(e555Money(profit),size:34,color:profit<0?red:E555Contrast.text),if(change!=null) text('${change>=0?'+':''}${change.toStringAsFixed(1)}% berbanding $previousLabel',size:12,bold:true,color:change>=0?green:red)])),const SizedBox(height:10),
          Row(children:[Expanded(child:amountCard('Jumlah Modal',modal,costs.length,false)),const SizedBox(width:9),Expanded(child:amountCard('Jumlah Jualan',income,sales.length,true))]),const SizedBox(height:10),
          card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[text('Pecahan Bayaran',bold:true),text('Jualan sahaja',size:12),const SizedBox(height:6),bar('Tunai',cash,income),bar('QR',qr,income)])),const SizedBox(height:10),
          card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[text('Ringkasan Jualan & Modal',bold:true),const SizedBox(height:7),group('Barang Dijual/Jualan',sales,true),group('Stok Masuk/Modal',costs,false)])),const SizedBox(height:12),
          Center(child:ElevatedButton.icon(onPressed:exporting?null:exportPdf,icon:exporting?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.picture_as_pdf_outlined,size:19),label:Text(exporting?'MENJANA PDF...':'Muat Turun Laporan (PDF)'),style:ElevatedButton.styleFrom(backgroundColor:E555Contrast.surface,foregroundColor:E555Contrast.text,minimumSize:const Size(0,44),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(28),side: BorderSide(color:E555Contrast.muted))))),
        ],
      ]))),const E555NavBar(width:double.infinity,height:66,activeIndex:1),
    ]));
  }
}
