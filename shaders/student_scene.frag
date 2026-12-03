#include <flutter/runtime_effect.glsl>
uniform vec2 uSize;
uniform float uAngle;
uniform vec3 uColor;
out vec4 fragColor;
void main() {
  vec2 p=(FlutterFragCoord().xy-uSize*0.5)/max(min(uSize.x,uSize.y)*0.5,1.0);
  vec2 light=vec2(cos(uAngle),sin(uAngle))*0.26;
  float r=length(p);
  float halo=exp(-5.0*dot(p-light,p-light))*0.28;
  float orbit=exp(-180.0*pow(r-0.82,2.0))*0.18;
  float glint=exp(-35.0*dot(p-light*2.8,p-light*2.8))*0.23;
  float alpha=clamp((halo+orbit+glint)*(1.0-smoothstep(0.83,1.0,r)),0.0,0.65);
  vec3 tint=mix(uColor,vec3(1.0),glint);
  fragColor=vec4(tint*alpha,alpha);
}
