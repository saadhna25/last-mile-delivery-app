const axios = require('axios');

const GOOGLE_MAPS_BASE_URL = 'https://maps.googleapis.com/maps/api';

/**
 * Calculate ETA using Google Maps Distance Matrix API
 * Called when driver marks order as "Picked Up"
 */
const calculateETA = async (origin, destination) => {
  try {
    const response = await axios.get(`${GOOGLE_MAPS_BASE_URL}/distancematrix/json`, {
      params: {
        origins: `${origin.lat},${origin.lng}`,
        destinations: `${destination.lat},${destination.lng}`,
        mode: 'driving',
        departure_time: 'now',
        traffic_model: 'best_guess',
        key: process.env.GOOGLE_MAPS_API_KEY,
      },
    });

    const data = response.data;

    if (data.status !== 'OK') {
      throw new Error(`Google Maps API error: ${data.status}`);
    }

    const element = data.rows[0]?.elements[0];

    if (!element || element.status !== 'OK') {
      throw new Error(`Route not found: ${element?.status || 'unknown'}`);
    }

    // Use duration_in_traffic if available, else duration
    const durationSeconds =
      element.duration_in_traffic?.value ?? element.duration?.value ?? 0;

    const etaMinutes = Math.ceil(durationSeconds / 60);
    const distanceKm = (element.distance?.value ?? 0) / 1000;

    return {
      etaMinutes,
      distanceKm: Math.round(distanceKm * 10) / 10,
      durationText: element.duration_in_traffic?.text ?? element.duration?.text,
      distanceText: element.distance?.text,
    };
  } catch (error) {
    console.error('ETA calculation error:', error.message);
    // Fallback: estimate based on straight-line distance
    const fallbackEta = estimateFallbackETA(origin, destination);
    return { etaMinutes: fallbackEta, isFallback: true };
  }
};

/**
 * Haversine formula fallback for when Maps API fails
 */
const estimateFallbackETA = (origin, destination) => {
  const R = 6371; // Earth radius in km
  const dLat = toRad(destination.lat - origin.lat);
  const dLng = toRad(destination.lng - origin.lng);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(origin.lat)) *
      Math.cos(toRad(destination.lat)) *
      Math.sin(dLng / 2) ** 2;
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  const distanceKm = R * c;
  // Assume average 30 km/h city speed + buffer
  return Math.ceil((distanceKm / 30) * 60 * 1.3);
};

const toRad = (deg) => (deg * Math.PI) / 180;

/**
 * Geocode an address string to lat/lng
 */
const geocodeAddress = async (address) => {
  try {
    const response = await axios.get(`${GOOGLE_MAPS_BASE_URL}/geocode/json`, {
      params: {
        address,
        key: process.env.GOOGLE_MAPS_API_KEY,
      },
    });

    if (
      response.data.status !== 'OK' ||
      !response.data.results[0]
    ) {
      throw new Error('Address could not be geocoded');
    }

    const { lat, lng } = response.data.results[0].geometry.location;
    const formattedAddress = response.data.results[0].formatted_address;

    return { lat, lng, formattedAddress };
  } catch (error) {
    throw new Error(`Geocoding failed: ${error.message}`);
  }
};

module.exports = { calculateETA, geocodeAddress };
