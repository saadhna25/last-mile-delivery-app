const mongoose = require('mongoose');

const locationSchema = new mongoose.Schema({
  orderId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Order',
    required: true,
    index: true,
  },
  driverId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Driver',
    required: true,
    index: true,
  },
  coordinates: {
    lat: { type: Number, required: true },
    lng: { type: Number, required: true },
  },
  recordedAt: {
    type: Date,
    default: Date.now,
    index: true,
  },
});

// TTL index: auto-delete location logs older than 7 days
locationSchema.index({ recordedAt: 1 }, { expireAfterSeconds: 604800 });

// Compound index for efficient queries
locationSchema.index({ orderId: 1, recordedAt: -1 });

module.exports = mongoose.model('Location', locationSchema);
