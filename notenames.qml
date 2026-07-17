//=============================================================================
//  MuseScore
//  Music Composition & Notation
//
//  Note Names Plugin (Movable-Do Solfege)
//
//  Copyright (C) 2012 Werner Schweer
//  Copyright (C) 2013 - 2021 Joachim Schmitz
//  Copyright (C) 2014 Jörn Eichler
//  Copyright (C) 2020 Johan Temmerman
//  Copyright (C) 2025 XiaoMigros
//  Copyright (C) 2026 Hillya
//
//  This program is free software; you can redistribute it and/or modify
//  it under the terms of the GNU General Public License version 2
//  as published by the Free Software Foundation and appearing in
//  the file LICENCE.GPL
//=============================================================================

import QtQuick
import MuseScore 3.0

MuseScore {
   version: "4.7"
   description: "Adds movable-do solfege as lyrics from the key signature at each note"
   title: "Note Names"
   categoryCode: "composing-arranging-tools"
   thumbnailName: "note_names.png"

   // TPC → written pitch name (MovableDo-style lookup)
   readonly property var tpcToTonalPitch: {
      "-1": "Fbb", "0": "Cbb", "1": "Gbb", "2": "Dbb", "3": "Abb", "4": "Ebb", "5": "Bbb",
      "6": "Fb",  "7": "Cb",  "8": "Gb",  "9": "Db",  "10": "Ab", "11": "Eb", "12": "Bb",
      "13": "F",  "14": "C",  "15": "G",  "16": "D",  "17": "A",  "18": "E",  "19": "B",
      "20": "F#", "21": "C#", "22": "G#", "23": "D#", "24": "A#", "25": "E#", "26": "B#",
      "27": "F##", "28": "C##", "29": "G##", "30": "D##", "31": "A##", "32": "E##", "33": "B##"
   }

   // Written pitch → movable-do solfege
   // Raised: do di re ri mi fa fi sol si la li ti
   // Lowered: do ti te la le sol se fa mi me re ra
   readonly property var tonalPitchToSolfege: {
      "A##": "ti", "A#": "li", "G##": "la", "G#": "si", "F##": "sol", "E##": "fi",
      "E#": "fa",  "D##": "mi", "D#": "ri", "C##": "re", "B##": "di", "B#": "do",
      "B": "ti",   "Bb": "te", "A": "la",  "G": "sol", "F#": "fi",  "F": "fa",
      "E": "mi",   "Eb": "me", "D": "re",  "C#": "di", "C": "do",  "Cb": "ti",
      "Cbb": "te", "Bbb": "la", "Ab": "le", "Abb": "sol", "Gb": "se", "Gbb": "fa",
      "Fb": "mi",  "Ebb": "re", "Fbb": "me", "Db": "ra", "Dbb": "do"
   }

   function nameNote(note, keyOffset) {
      if (typeof note.tpc === "undefined")
         return qsTr("?")
      var relTpc = (parseInt(note.tpc) - keyOffset + 35 + 1) % 35 - 1
      var tonalPitch = tpcToTonalPitch[String(relTpc)]
      if (!tonalPitch)
         return qsTr("?")
      return tonalPitchToSolfege[tonalPitch] || qsTr("?")
   }

   function chordTick(chord) {
      var tick = chord.tick
      if (typeof tick === "undefined" && chord.fraction)
         tick = chord.fraction.ticks
      return tick
   }

   function removeSolfegeLyrics(chord, pattern) {
      for (var j = chord.lyrics.length - 1; j >= 0; j--) {
         if (pattern.test(chord.lyrics[j].text))
            chord.remove(chord.lyrics[j])
      }
   }

   function positionCursorAtChord(chord, cursor) {
      cursor.staffIdx = chord.vStaffIdx
      cursor.voice = chord.voice
      cursor.rewindToTick(chordTick(chord))
   }

   function keyOffsetAt(chord, cursor) {
      positionCursorAtChord(chord, cursor)
      return cursor.keySignature
   }

   onRun: {
      if (curScore.selection.elements.length == 0) {
         curScore.startCmd("Add solfege to score")
         cmd("select-all")
      } else {
         curScore.startCmd("Add solfege selection")
      }

      var cursor = curScore.newCursor()
      var solfegePattern = /^(do|di|re|ri|mi|fa|fi|sol|si|la|li|ti|te|le|se|me|ra|[♯#♭b]?[1-7]|[A-H](♭|♯)*)$/i

      // Get list of chords (saves calculations)
      var chordList = []
      for (var el of curScore.selection.elements) {
         if (el.type == Element.NOTE && el.parent.type == Element.CHORD) {
            var add = true
            for (var chord of chordList) {
               if (chord.is(el.parent)) {
                  add = false
                  break
               }
            }
            if (add) {
               chordList.push(el.parent)
            }
         }
      }

      for (var chord of chordList) {
         var keyOffset = keyOffsetAt(chord, cursor)
         removeSolfegeLyrics(chord, solfegePattern)

         var verseIdx = 0
         for (var i in chord.notes) {
            var note = chord.notes[i]
            // Remove legacy note-attached text from older plugin versions
            for (var element of note.elements) {
               if (element.type == Element.TEXT && solfegePattern.test(element.text))
                  note.remove(element)
            }
            if (!note.selected)
               continue

            positionCursorAtChord(chord, cursor)
            var lyr = newElement(Element.LYRICS)
            lyr.text = nameNote(note, keyOffset)
            lyr.verse = verseIdx++
            cursor.add(lyr)
         }
      }
      curScore.endCmd()
      quit()
   }
}
