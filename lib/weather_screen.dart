
import 'dart:convert';

import 'package:city_weather_app/api_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {

  final _searchCtr = TextEditingController(text: "Dhaka");
  bool _loading = false;
  String? _error;
  String? _reslovedCity;

  //current
  double? _tempC;
  double? _windKmp;
  int? _wCode;
  String? _wText;

  double? _hi, _lo;

  List<_Hourly> _hourlies = [];
  List<_Daily> _dailies = [];

  Future<void> _fetch(String city)async{
    setState(() {
      _loading = true;
      _error= null;
    });

    try{
      final getGeoData = await ApiService.geoLocation(city);

      // final url = Uri.parse("https://api.open-meteo.com/v1/forecast?latitude=${getGeoData.lat}&longitude=${getGeoData.lon}&daily=temperature_2m_max,temperature_2m_min,sunrise,sunset&hourly=temperature_2m,weather_code,wind_speed_10m&current=temperature_2m,weather_code,wind_speed_10m&timezone=auto");
      final url = Uri.parse("https://api.open-meteo.com/v1/forecast?latitude=${getGeoData.lat}&longitude=${getGeoData.lon}&current=temperature_2m,weather_code,wind_speed_10m&hourly=temperature_2m,weather_code,wind_speed_10m&daily=temperature_2m_max,temperature_2m_min,sunrise,sunset&forecast_days=10&timezone=Asia%2FDhaka");

      final res = await http.get(url);
      // print ("weather: ${res.body}");

      if(res.statusCode != 200) throw Exception("Weather failed ${res.statusCode}");

      //current
      final deData = jsonDecode(res.body) as Map<String, dynamic>;

      final current = deData['current'] as Map<String, dynamic>;
      final tempC = (current['temperature_2m'] as num).toDouble();
      final windKph = (current['wind_speed_10m'] as num).toDouble();
      final wCode = (current['weather_code'] as num).toInt();
      final wText = current['weather_code'].toString();

      //hourly
      final hourly = (deData['hourly']) as Map<String, dynamic>;
      final hTimes = List<String>.from(hourly['time'] as List);
      final hTemps = List<num>.from(hourly['temperature_2m'] as List);
      final hCodes = List<num>.from(hourly['weather_code'] as List);
      final outHourly = <_Hourly> [];

      for (var i = 0; i < hTimes.length; i++){
        outHourly.add(_Hourly(DateTime.parse(hTimes[i]), (hTemps[i]).toDouble(), (hCodes[i]).toInt() ));
      }

      //daily
      final daily = deData['daily'] as Map<String, dynamic>;
      final dDates = List<String>.from(daily['time'] as List);
      final dTempsMax = List<num>.from(daily['temperature_2m_max'] as List);
      final dTempsMin = List<num>.from(daily['temperature_2m_min'] as List);
      final outDaily = <_Daily> [];

      for (var i = 0; i < dDates.length; i++){
        outDaily.add(_Daily(DateTime.parse(dDates[i]), (dTempsMax[i]).toDouble(), (dTempsMin[i]).toDouble()));
      }

      //------------------ SET STATE ------------------

      setState(() {
        _reslovedCity = getGeoData.city;
        _tempC = tempC;
        _wCode = wCode;
        _wText = _codeToText(wCode);
        _windKmp = windKph;
        _hourlies = outHourly;
        _dailies = outDaily;
        //max today
      });

    }catch(e){
      throw Exception(e.toString());
    }finally{
      setState(() {
        _loading = false;
      });
    }

  }

  //---------------------------------------------------------------------
  // Weather Code Mappers
  //---------------------------------------------------------------------

  String _codeToText(int? c){
    if (c == null) return "--";
    if (c == 0) return "Clear Sky";
    if([1,2,3].contains(c)) return "Mainly Clear";
    if([45, 48].contains(c)) return "Fog";
    if([51, 53, 55, 56, 57].contains(c)) return "Drizzle";
    if([61, 63, 65, 66, 67].contains(c)) return "Rain";
    if([71, 73, 75, 77].contains(c)) return "Snow";
    if([80, 81, 82].contains(c)) return "Rain Showers";
    if([85, 86].contains(c)) return "Snow Showers";
    if(c == 95) return "Thunderstorm";
    if(c == 96) return "Hail";
    return "Cloudy";
  }
  IconData _codeToIcon(int? c){
    if (c == 0) return Icons.sunny;
    if([1,2,3].contains(c)) return Icons.cloud_outlined;
    if([45, 48].contains(c)) return Icons.foggy;
    if([51, 53, 55, 56, 57].contains(c)) return Icons.grain_sharp;
    if([61, 63, 65, 66, 67].contains(c)) return Icons.water_drop;
    if([71, 73, 75, 77].contains(c)) return Icons.ac_unit;
    if([80, 81, 82].contains(c)) return Icons.deblur_rounded;
    if([85, 86].contains(c)) return Icons.snowing;
    if(c == 95) return Icons.thunderstorm;
    if(c == 96) return Icons.thunderstorm;
    return Icons.cloud;
  }

  @override
  void initState() {
    // TODO: implement initState
    _fetch("Dhaka");
    super.initState();
  }

  //---------------------------------------------------------------------
  // UI
  //---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: ()=> _fetch(_searchCtr.text),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.blue,
                Colors.blueAccent,
                Colors.white70,
              ]
            )
          ),
          child: SafeArea(
            child: ListView(
              padding: EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(child: TextField(
                      style: TextStyle(color: Colors.white),
                      controller: _searchCtr,
                      onSubmitted: (v) => _fetch(v),
                      decoration: InputDecoration(
                        labelText: "Enter city (e.g. Dhaka",
                        labelStyle: TextStyle(color: Colors.white),
                        hintText: "Search",
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.white.withOpacity(0.5)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.white),
                        )
                      ),
                    )),
                    const SizedBox(width: 8,),
                    FilledButton(onPressed: _loading? null : ()=> _fetch(_searchCtr.text), child: Text("Go"))
                  ],
                ),

                const SizedBox(height: 16,),

                if(_loading)const LinearProgressIndicator(),

                if(_error != null) Text(_error!, style: TextStyle(color:  Colors.red),),

                const SizedBox(height: 8,),

                //------------------------------------------------------------
                // Location & Current Weather
                //------------------------------------------------------------

                Column(children: [
                  Text("My Location", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),),
                  Text(_reslovedCity ?? 'Bangladesh', style: TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold),),

                ],),
                const SizedBox(height: 16,),
                if(_tempC != null)...[
                  Center(child: Text("${_tempC!.toStringAsFixed(0)} °C", style: TextStyle(color: Colors.white, fontSize: 96, fontWeight: FontWeight.bold),))
                ],
                if(_windKmp != null)
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text("Sunny conditions likely through today. wind up to ${_windKmp} km/h"),
                    ),
                  ),

                const SizedBox(height: 12,),

                //------------------------------------------------------------
                // Hourly Forecast
                //------------------------------------------------------------

                if(_hourlies.isNotEmpty)
                  Card(
                    color: Colors.white,
                    child: SizedBox(height: 200,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                        itemBuilder: (_, __) => const SizedBox(width: 12,), separatorBuilder: (_, i){
                        final h = _hourlies[i];
                        // final label = i == 0? "Now" : h.t.hour.toString();
                        final label = i == 0 ? "Now" : DateFormat('ha').format(h.t);

                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(label),
                            Icon(_codeToIcon(h.code)),
                            Text("${h.temp.toStringAsFixed(0)} °C")
                          ],
                        );

                    }, itemCount: _hourlies.length),
                    ),
                  ),

                const SizedBox(height: 12,),

                //------------------------------------------------------------
                // Daily Forecast
                //------------------------------------------------------------
                if(_dailies.isNotEmpty)
                  Card(
                    color: Colors.white,
                    child: SizedBox(height: 200,
                    child: ListView.separated(
                      // scrollDirection: Axis.horizontal,
                        itemBuilder: (_, __) => const SizedBox(width: 12,), separatorBuilder: (_, i){
                        final d = _dailies[i];
                        // final label = i == 0? "Now" : d.t.hour.toString();
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Text("${DateFormat('EEE, MMM d').format(d.date)} Max: ${d.tMax.toStringAsFixed(0)} °C Min: ${d.tMin.toStringAsFixed(0)} °C",
                            ),
                            const SizedBox(height: 8,)
                          ],
                        );

                    }, itemCount: _dailies.length),
                    ),
                  ),

              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hourly{
  final DateTime t;
  final double temp;
  final int code;

  _Hourly(this.t, this.temp, this.code);
}
class _Daily{
  final DateTime date;
  final double tMin, tMax;

  _Daily(this.date, this.tMax, this.tMin);


}
