// SPDX-License-Identifier: GPL-3.0-or-later
//
// Writes test/fixtures/ac_reference.json with the output of the original
// IRremoteESP8266 classes, for comparison with the Dart encoders.
//
// Build and run from the repository root (bash, g++):
//
//   R=references/IRremoteESP8266
//   g++ -std=gnu++17 -O1 -w -DUNIT_TEST -D_IR_LOCALE_=en-AU \
//     -I$R/src -I$R/test tools/generate_ac_reference.cpp \
//     $(ls $R/src/*.cpp) -o build/ac_reference
//   build/ac_reference > test/fixtures/ac_reference.json

#include <cstdint>
#include <functional>
#include <iostream>
#include <string>
#include <vector>

#include "IRsend_test.h"
#include "ir_Coolix.h"
#include "ir_Daikin.h"
#include "ir_Gree.h"
#include "ir_LG.h"
#include "ir_Midea.h"
#include "ir_Mitsubishi.h"
#include "ir_Samsung.h"
#include "ir_Vestel.h"

using stdAc::fanspeed_t;
using stdAc::opmode_t;
using stdAc::swingh_t;
using stdAc::swingv_t;

struct State {
  bool power;
  int mode;  // cool, heat, dry, fan, auto
  int temp;
  int fan;  // auto, low, medium, high
  bool v;
  bool h;
};

const opmode_t kModes[] = {opmode_t::kCool, opmode_t::kHeat, opmode_t::kDry,
                           opmode_t::kFan, opmode_t::kAuto};
const char *kModeNames[] = {"cool", "heat", "dry", "fan", "auto"};
const char *kFanNames[] = {"auto", "low", "medium", "high"};

swingv_t swingV(bool on) { return on ? swingv_t::kAuto : swingv_t::kOff; }
swingh_t swingH(bool on) { return on ? swingh_t::kAuto : swingh_t::kOff; }

fanspeed_t fan(int speed, fanspeed_t low, fanspeed_t high) {
  const fanspeed_t speeds[] = {fanspeed_t::kAuto, low, fanspeed_t::kMedium,
                               high};
  return speeds[speed];
}

std::vector<uint32_t> take(IRsendTest &sender) {
  // An odd index means that the last entry is a space; it carries no signal.
  const size_t length = sender.last + (sender.last & 1 ? 0 : 1);
  std::vector<uint32_t> out(sender.output, sender.output + length);
  sender.reset();
  return out;
}

using Encoder = std::function<std::vector<uint32_t>(const State &, const State *)>;

Encoder gree(gree_ac_remote_model_t model) {
  return [model](const State &s, const State *) {
    IRGreeAC ac(0);
    ac.begin();
    ac.setModel(model);
    ac.setPower(s.power);
    ac.setMode(ac.convertMode(kModes[s.mode]));
    ac.setTemp(s.temp);
    ac.setFan(ac.convertFan(fan(s.fan, fanspeed_t::kMin, fanspeed_t::kHigh)));
    ac.setSwingVertical(s.v, ac.convertSwingV(swingV(s.v)));
    ac.setSwingHorizontal(ac.convertSwingH(swingH(s.h)));
    ac.setLight(true);
    ac.send();
    return take(ac._irsend);
  };
}

std::vector<uint32_t> midea(const State &s, const State *prev) {
  IRMideaAC ac(0);
  ac.begin();
  ac.setPower(s.power);
  ac.setMode(ac.convertMode(kModes[s.mode]));
  ac.setUseCelsius(true);
  ac.setTemp(s.temp, true);
  ac.setEnableSensorTemp(false);
  ac.setFan(ac.convertFan(fan(s.fan, fanspeed_t::kLow, fanspeed_t::kHigh)));
  ac.setSwingVToggle(s.power && s.v != (prev && prev->v));
  ac.send();
  return take(ac._irsend);
}

std::vector<uint32_t> coolix(const State &s, const State *prev) {
  IRCoolixAC ac(0);
  ac.begin();
  ac.setPower(s.power);
  if (s.power) {
    ac.setTemp(s.temp);
    ac.setMode(ac.convertMode(kModes[s.mode]));
    ac.setFan(ac.convertFan(fan(s.fan, fanspeed_t::kLow, fanspeed_t::kHigh)));
    ac.clearSensorTemp();
    ac.setZoneFollow(false);
  }
  ac.send();
  if (s.power && s.v != (prev && prev->v)) {
    ac.setSwing();
    ac.send();
  }
  return take(ac._irsend);
}

Encoder lg(lg_ac_remote_model_t model) {
  return [model](const State &s, const State *prev) {
    IRLgAc ac(0);
    ac.begin();
    ac.setModel(model);
    ac.setPower(s.power);
    ac.setMode(ac.convertMode(kModes[s.mode]));
    ac.setTemp(s.temp);
    ac.setFan(ac.convertFan(fan(s.fan, fanspeed_t::kLow, fanspeed_t::kHigh)));
    switch (model) {
      case lg_ac_remote_model_t::AKB74955603:
        // Without a previous state the swing message is always sent.
        ac.setSwingV(ac.convertSwingV(swingV(prev ? prev->v : !s.v)));
        ac.updateSwingPrev();
        ac.setSwingV(ac.convertSwingV(swingV(s.v)));
        break;
      case lg_ac_remote_model_t::AKB73757604:
        ac.setSwingH(prev ? prev->h : !s.h);
        ac.updateSwingPrev();
        ac.setSwingH(s.h);
        break;
      default:
        if (s.v != (prev && prev->v)) ac.setSwingV(kLgAcSwingVToggle);
    }
    ac.send();
    return take(ac._irsend);
  };
}

std::vector<uint32_t> samsung(const State &s, const State *) {
  IRSamsungAc ac(0);
  ac.begin();
  ac.stateReset(true, s.power);
  ac.setPower(s.power);
  ac.setMode(ac.convertMode(kModes[s.mode]));
  ac.setTemp(s.temp);
  ac.setFan(ac.convertFan(fan(s.fan, fanspeed_t::kLow, fanspeed_t::kHigh)));
  ac.setSwing(s.v);
  ac.setSwingH(s.h);
  ac.setMode(ac.convertMode(kModes[s.mode]));
  ac.send();
  return take(ac._irsend);
}

std::vector<uint32_t> daikin(const State &s, const State *) {
  IRDaikinESP ac(0);
  ac.begin();
  ac.setPower(s.power);
  ac.setMode(ac.convertMode(kModes[s.mode]));
  ac.setTemp(s.temp);
  ac.setFan(ac.convertFan(fan(s.fan, fanspeed_t::kLow, fanspeed_t::kMax)));
  ac.setSwingVertical(s.v);
  ac.setSwingHorizontal(s.h);
  ac.send();
  return take(ac._irsend);
}

std::vector<uint32_t> mitsubishi(const State &s, const State *) {
  IRMitsubishiAC ac(0);
  ac.begin();
  ac.setPower(s.power);
  ac.setMode(ac.convertMode(kModes[s.mode]));
  ac.setTemp(s.temp);
  ac.setFan(ac.convertFan(fan(s.fan, fanspeed_t::kLow, fanspeed_t::kMax)));
  ac.setVane(ac.convertSwingV(swingV(s.v)));
  ac.setVaneLeft(ac.convertSwingV(swingV(s.v)));
  ac.setWideVane(ac.convertSwingH(swingH(s.h)));
  ac.setISave10C(false);
  ac.send();
  return take(ac._irsend);
}

std::vector<uint32_t> vestel(const State &s, const State *) {
  IRVestelAc ac(0);
  ac.begin();
  ac.setPower(s.power);
  ac.setMode(ac.convertMode(kModes[s.mode]));
  ac.setTemp(s.temp);
  ac.setFan(ac.convertFan(fan(s.fan, fanspeed_t::kLow, fanspeed_t::kHigh)));
  ac.setSwing(s.v);
  ac.setTurbo(false);
  ac.setIon(false);
  ac.setSleep(false);
  ac.send();
  return take(ac._irsend);
}

// FNV-1a over every previous state, power, mode, temperature, fan and swing.
uint32_t hashAll(const Encoder &encode) {
  uint32_t hash = 2166136261u;
  const auto add = [&hash](uint32_t value) { hash = (hash ^ value) * 16777619u; };
  const State off{true, 0, 24, 0, false, false};
  const State on{true, 0, 24, 0, true, true};
  const State *previous[] = {nullptr, &off, &on};
  for (const State *prev : previous)
    for (int power = 0; power < 2; power++)
      for (int mode = 0; mode < 5; mode++)
        for (int temp = 16; temp <= 30; temp++)
          for (int speed = 0; speed < 4; speed++)
            for (int swing = 0; swing < 4; swing++) {
              const State s{power == 1, mode, temp, speed, (swing & 1) != 0,
                            (swing & 2) != 0};
              const auto pattern = encode(s, prev);
              add(pattern.size());
              for (const uint32_t value : pattern) add(value);
            }
  return hash;
}

int main() {
  const std::vector<std::pair<const char *, Encoder>> protocols = {
      {"gree", gree(gree_ac_remote_model_t::YAW1F)},
      {"greeYbofb", gree(gree_ac_remote_model_t::YBOFB)},
      {"midea", midea},
      {"coolix", coolix},
      {"lgAkb74955603", lg(lg_ac_remote_model_t::AKB74955603)},
      {"lgAkb73757604", lg(lg_ac_remote_model_t::AKB73757604)},
      {"lg6711a20083v", lg(lg_ac_remote_model_t::LG6711A20083V)},
      {"samsung", samsung},
      {"daikin", daikin},
      {"mitsubishi", mitsubishi},
      {"vestel", vestel},
  };
  const std::vector<State> cases = {
      {true, 0, 24, 0, false, false},  {false, 0, 24, 0, false, false},
      {true, 0, 16, 0, false, false},  {true, 0, 30, 0, false, false},
      {true, 1, 22, 1, false, false},  {true, 2, 24, 0, false, false},
      {true, 3, 24, 3, false, false},  {true, 4, 25, 0, false, false},
      {true, 0, 24, 2, false, false},  {true, 0, 24, 0, true, false},
      {true, 0, 24, 0, false, true},   {true, 0, 24, 0, true, true},
  };
  std::cout << "{";
  const char *separator = "\n";
  for (const auto &[name, encode] : protocols) {
    std::cout << separator << "\"" << name << "\":{\"hash\":" << hashAll(encode)
              << ",\"cases\":[";
    separator = ",\n";
    const char *comma = "\n";
    for (const State &s : cases) {
      std::cout << comma << "{\"power\":" << (s.power ? "true" : "false")
                << ",\"mode\":\"" << kModeNames[s.mode]
                << "\",\"temperature\":" << s.temp << ",\"fanSpeed\":\""
                << kFanNames[s.fan]
                << "\",\"swingVertical\":" << (s.v ? "true" : "false")
                << ",\"swingHorizontal\":" << (s.h ? "true" : "false")
                << ",\"pattern\":[";
      comma = ",\n";
      const char *inner = "";
      for (const uint32_t value : encode(s, nullptr)) {
        std::cout << inner << value;
        inner = ",";
      }
      std::cout << "]}";
    }
    std::cout << "]}";
  }
  std::cout << "\n}\n";
}
