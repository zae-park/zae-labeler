// v1.11.0(main)에서 저장한 라벨·프로젝트 JSON. 하위 호환 테스트용 — 고치지 마세요.
// ignore_for_file: lines_longer_than_80_chars
const legacyLabelsV111 = r'''
{
  "labels": {
    "singleClassification": {
      "data_id": "d",
      "data_path": "a.png",
      "labeled_at": "2026-01-02T03:04:05.000Z",
      "label_data": {
        "label": "cat"
      }
    },
    "multiClassification": {
      "data_id": "d",
      "data_path": null,
      "labeled_at": "2026-01-02T03:04:05.000Z",
      "label_data": {
        "labels": [
          "outdoor",
          "night"
        ]
      }
    },
    "crossClassification": {
      "data_id": "pair",
      "data_path": null,
      "labeled_at": "2026-01-02T03:04:05.000Z",
      "label_data": {
        "sourceId": "s",
        "targetId": "t",
        "relation": "same"
      }
    },
    "singleClassSegmentation": {
      "data_id": "d",
      "data_path": null,
      "labeled_at": "2026-01-02T03:04:05.000Z",
      "label_data": {
        "segments": {
          "object": {
            "indices": [
              {
                "x": 0,
                "y": 0,
                "count": 1
              },
              {
                "x": 0,
                "y": 1,
                "count": 2
              },
              {
                "x": 5,
                "y": 7,
                "count": 1
              }
            ],
            "class_label": "object"
          }
        },
        "grid_size": 64
      }
    },
    "multiClassSegmentation": {
      "data_id": "d",
      "data_path": null,
      "labeled_at": "2026-01-02T03:04:05.000Z",
      "label_data": {
        "segments": {
          "sky": {
            "indices": [
              {
                "x": 0,
                "y": 0,
                "count": 1
              },
              {
                "x": 0,
                "y": 1,
                "count": 1
              }
            ],
            "class_label": "sky"
          },
          "road": {
            "indices": [
              {
                "x": 9,
                "y": 9,
                "count": 1
              }
            ],
            "class_label": "road"
          }
        }
      }
    },
    "boundingBox": {
      "data_id": "d",
      "data_path": null,
      "labeled_at": "2026-01-02T03:04:05.000Z",
      "label_data": {
        "boxes": [
          {
            "class": "car",
            "x": 0.1,
            "y": 0.2,
            "w": 0.3,
            "h": 0.4
          }
        ]
      }
    },
    "polygon": {
      "data_id": "d",
      "data_path": null,
      "labeled_at": "2026-01-02T03:04:05.000Z",
      "label_data": {
        "polygons": [
          {
            "class": "tree",
            "points": [
              [
                0.1,
                0.1
              ],
              [
                0.5,
                0.1
              ],
              [
                0.3,
                0.6
              ]
            ]
          }
        ]
      }
    },
    "keypoint": {
      "data_id": "d",
      "data_path": null,
      "labeled_at": "2026-01-02T03:04:05.000Z",
      "label_data": {
        "instances": [
          {
            "points": [
              {
                "name": "nose",
                "x": 0.5,
                "y": 0.25
              },
              {
                "name": "left_eye",
                "x": 0.4,
                "y": 0.2,
                "visible": false
              }
            ]
          }
        ]
      }
    },
    "textSpan": {
      "data_id": "d",
      "data_path": null,
      "labeled_at": "2026-01-02T03:04:05.000Z",
      "label_data": {
        "spans": [
          {
            "start": 0,
            "end": 5,
            "class": "PER",
            "text": "Alice"
          }
        ]
      }
    }
  },
  "project": {
    "id": "p",
    "name": "P",
    "mode": "boundingBox",
    "classes": [
      "car"
    ],
    "dataInfos": [],
    "review": {
      "approved": [
        "d1"
      ],
      "needs_fix": {
        "d2": "blur"
      },
      "ai_suggested": {
        "d3": "bot"
      }
    }
  }
}
''';
