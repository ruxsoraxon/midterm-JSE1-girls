# Listing photo classifier

This directory contains the client-side Teachable Machine classifier used by
the Post a room flow to flag photos that may not show an apartment or room.

- `listing_photo_classifier.dart` loads the bundled model and labels, prepares
  image tensors, runs inference, and returns the highest-scoring label.
- `listing_photo_inference_factory.dart` selects the platform-specific
  inference runner. Native platforms use an isolate; web initializes LiteRT's
  browser runtime and uses its web-compatible interpreter wrapper.

The model and its output labels live in `assets/model/`. The form treats
classification as a warning only: users can keep a flagged photo or continue
if checking fails.
