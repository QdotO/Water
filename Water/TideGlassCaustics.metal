#include <metal_stdlib>
using namespace metal;

// Analytic, layered optical study: curved-wall projection, animated cellular
// caustics, an elliptical water surface and a thick reflective glass foot.
// This is a bounded real-time approximation, not a ray-traced fluid simulation.
static float2 tideHash(float2 p) {
    return fract(sin(float2(dot(p,float2(127.1,311.7)),
                            dot(p,float2(269.5,183.3)))) * 43758.5453);
}
static float tideCaustic(float2 p, float t) {
    p += float2(sin(p.y*1.32+t*.43)+sin(p.x*.83-p.y*.92-t*.31),
                cos(p.x*1.13-t*.37)+sin(p.y*.77+p.x*.62+t*.28))*.72;
    p += float2(sin(p.y*2.65+p.x*.62+t*.2), cos(p.x*2.31-p.y*.48-t*.16))*.20;
    float2 cell=floor(p), f=fract(p);
    float a=100, b=100;
    for(int j=-1;j<=1;j++) for(int i=-1;i<=1;i++) {
        float2 g=float2(i,j), h=tideHash(cell+g);
        float2 o=.5+.38*sin(6.2831853*h+t*.28);
        float2 r=g+o-f;
        float d=dot(r,r);
        if(d<a){b=a;a=d;} else if(d<b){b=d;}
    }
    float edge=max(0.0,sqrt(b)-sqrt(a));
    float core=exp(-edge*edge*720.0);
    float halo=exp(-edge*edge*45.0)*.64;
    float focus=.60+.40*sin(p.x*1.9+p.y*2.4+t*.4);
    return (core+halo)*focus;
}
static float tideBand(float p,float center,float width) {
    float q=(p-center)/width; return exp(-q*q);
}
static float3 tideLight(float c) {
    return float3(.34,.78,1.0)*c + float3(1.25,.88,.58)*pow(max(c-.48,0.0),2.0);
}
static float tideEllipseRing(float2 p,float2 radius,float width) {
    float d=(length(p/radius)-1.0)*radius.y;
    return exp(-d*d/(width*width));
}

[[ stitchable ]] half4 tideGlassOptics(float2 position, half4 color,
                                     float2 size,float time,float fraction,float tilt) {
    float2 uv=position/max(size,float2(1));
    float x=(uv.x-.5)/.47;
    float y=uv.y;
    float t=time*.65;
    float aa=1.0/max(size.y,1.0);
    float radial=sqrt(max(0.0,1.0-x*x));
    const float top=.058, ellipse=.037;
    // The inner floor and outer heel are separate curved boundaries. Their
    // separation is the solid glass thickness; water cannot enter that region.
    const float innerRadius=.947, floorCenter=.851;
    float innerRadial=sqrt(max(0.0,1.0-pow(x/innerRadius,2.0)));
    float innerFloorFront=floorCenter+.032*innerRadial;
    float outerHeelFront=.885+.078*radial;
    float topBack=top-ellipse*radial;
    float baseFront=outerHeelFront;
    float shell=(1-smoothstep(.995,1.005,abs(x))) *
                smoothstep(topBack-aa,topBack+aa,y) *
                (1-smoothstep(baseFront-aa,baseFront+aa,y));
    if(shell<.001) {
        float glow=exp(-x*x*2.8)*exp(-pow((y-.969)/.026,2.0));
        float reflection=tideCaustic(float2(x*4.0,(y-.96)*100),t);
        float a=glow*.26*step(.001,fraction);
        return half4(half3(float3(.06,.40,.57)*(reflection*.5+.25)*a),half(a))*color.a;
    }

    // The clear shell transmits the host background; broad and very narrow
    // studio-strip reflections make its thickness legible without white outlines.
    float fresnel=pow(1-radial,3.0);
    // Large cool-white key above camera-left, with a weaker right-hand fill.
    // The broad reflected softbox and adjacent dark seam give the wall thickness.
    float keyHeight=.68+.32*exp(-pow((y-.27)/.48,2.0));
    float key=tideBand(x,-.895,.055)*1.10 + tideBand(x,-.825,.075)*.33;
    float fill=tideBand(x,.90,.035)*.58 + tideBand(x,.81,.08)*.18;
    float edge=tideBand(x,-.975,.006)*.58 + tideBand(x,.981,.005)*.73;
    float wall=(key*keyHeight+fill+edge);
    float alpha=.055+fresnel*.34+wall*.57;
    float3 rgb=float3(.075,.14,.25)*alpha+float3(.92,.96,1.0)*wall*.88;
    rgb+=float3(.10,.18,.28)*tideBand(x,-.63,.18)*.16;

    float waterY=mix(floorCenter,.103,saturate(fraction));
    waterY+=tilt*x*.012;
    float ripple=(sin(x*9+t*.7)+sin(x*17-t*.53)*.35)*.0013;
    float surfaceDepth=.032*innerRadial;
    float waterBack=waterY-surfaceDepth+ripple;
    float waterFront=waterY+surfaceDepth+ripple;
    float waterMask=smoothstep(waterBack-aa,waterBack+aa,y)*
                    (1-smoothstep(innerFloorFront-aa,innerFloorFront+aa,y))*
                    (1-smoothstep(innerRadius-.004,innerRadius+.004,abs(x)))*step(.001,fraction);

    if(waterMask>0) {
        float depth=saturate((y-waterY)/max(innerFloorFront-waterY,.001));
        // Cylindrical lens projection bends and compresses the light at the walls.
        float lens=asin(clamp(x,-.999,.999));
        float2 p=float2(lens*3.7,(y-waterY)*13.0);
        float nearLight=tideCaustic(p+float2(.0,t*.10),t);
        float farLight=tideCaustic(p*1.27+float2(3.6,-t*.07),t*.82);
        float caustic=nearLight*.76+farLight*.16;
        float baseGlow=pow(depth,3.2);
        float sideGlow=pow(abs(x),5.0)*.24;
        float3 water=mix(float3(.006,.24,.46),float3(.018,.49,.74),depth*.84);
        water*=.78+.22*radial;
        // The same key refracts down to a focused pool near the lower left/center.
        float focus=tideBand(x,-.18,.48)*pow(depth,3.5);
        float leftTransmission=tideBand(x,-.77,.17)*(.20+.65*depth);
        water+=float3(.025,.28,.42)*(baseGlow+sideGlow);
        water+=float3(.16,.43,.56)*focus+float3(.07,.25,.38)*leftTransmission;
        water+=tideLight(caustic)*(.23+.53*depth+sideGlow+focus*.48);
        // A second projection on the horizontal surface supplies compressed
        // ripples and reflected caustic detail rather than a flat ellipse.
        float surface=1-smoothstep(waterFront-aa,waterFront+aa,y);
        float z=(y-waterY)/.032;
        float surfaceLight=tideCaustic(float2(x*4.3,z*3.0),t);
        float3 surfaceColor=float3(.012,.29,.47)+tideLight(surfaceLight)*.83;
        surfaceColor+=float3(.10,.28,.43)*pow(1-abs(z)*.5,3.0);
        water=mix(water,surfaceColor,surface*.83);
        float meniscus=tideBand(y,waterFront,.0015)+tideBand(y,waterBack,.0011)*.65;
        water+=float3(.40,.81,1.0)*meniscus*.82;
        float waterAlpha=.94*waterMask;
        rgb=water*waterAlpha+rgb*(1-waterAlpha);
        alpha=waterAlpha+alpha*(1-waterAlpha);
        // Reflections sit on the exterior glass, in front of the water volume.
        rgb+=float3(.86,.94,1.0)*wall*.62*waterMask;
    }

    // A filled solid-glass heel, parameterized by depth between its two
    // surfaces. Reflections bend with the heel instead of being independent rings.
    float heelMask=smoothstep(innerFloorFront-aa,innerFloorFront+aa,y);
    float heelDepth=saturate((y-innerFloorFront)/max(outerHeelFront-innerFloorFront,.008));
    float lowerNormal=pow(abs(x),5.0);
    float focus=tideBand(x,-.16,.40);
    float darkBand=tideBand(heelDepth,.58,.17);
    float upperReflection=tideBand(heelDepth,.12,.08);
    float lowerReflection=tideBand(heelDepth,.88,.050);
    float innerLip=tideBand(y,innerFloorFront,.0015);
    float floorPattern=tideCaustic(float2(asin(clamp(x,-.999,.999))*3.9,heelDepth*2.4),t);
    float wet=fraction>.001 ? 1.0 : 0.0;
    float3 heelColor=float3(.060,.13,.20)*(1.0-darkBand*.50);
    heelColor+=float3(.15,.27,.37)*lowerNormal*.40;
    heelColor+=float3(.70,.88,1.0)*upperReflection*(.70+.48*lowerNormal);
    heelColor+=float3(.68,.86,.98)*lowerReflection*(.90+.55*lowerNormal);
    // Soft refracted detail exists inside the upper glass, separated from the
    // underside by a darker optical band. Empty glass retains its own reflections.
    float transmitted=wet*(1.0-smoothstep(.12,.50,heelDepth));
    heelColor+=tideLight(floorPattern)*transmitted*(.13+focus*.30);
    heelColor+=float3(.15,.40,.57)*transmitted*focus*.55;
    heelColor+=float3(.70,.88,1.0)*innerLip*(.30+.30*lowerNormal);
    heelColor+=float3(.90,.95,1.0)*wall*.28*(1.0-heelDepth);
    // The curved underside focuses the key into a broad central reflection.
    heelColor+=float3(.55,.84,1.0)*tideBand(heelDepth,.82,.11)*tideBand(x,-.13,.34)*.65;
    float heelAlpha=.68;
    rgb=mix(rgb,heelColor*heelAlpha,heelMask);
    alpha=mix(alpha,heelAlpha,heelMask);

    // Show the rear half of the same inner floor through the glass. Together
    // with its front lip this reads as a horizontal floor, including when dry.
    float floorRim=tideEllipseRing(float2(x,y-floorCenter),float2(innerRadius,.032),.0015);
    float floorReflection=floorRim*(.22+.45*wet)*(.65+.35*lowerNormal);
    rgb+=float3(.66,.88,1.0)*floorReflection;
    alpha=max(alpha,floorReflection*.70);

    // One continuous lower contour follows the rounded outer heel.
    float heelEdge=tideBand(y,outerHeelFront,.0013);
    float rim=tideEllipseRing(float2(x,y-top),float2(1,.037),.0013);
    rim+=tideEllipseRing(float2(x/.984,y-top),float2(1,.030),.00075)*.60;
    float highlights=rim*(.42+.56*pow(abs(x),.6))+heelEdge*(.30+.45*lowerNormal);
    float3 rimColor=fraction<=.001 ? float3(1.0,.78,.42) : float3(.88,.95,1.0);
    rgb+=rimColor*highlights;
    alpha=max(alpha,saturate(highlights*.85));
    // A soft shoulder on HDR-like highlights preserves detail instead of clipping.
    rgb=rgb/(1.0+rgb*.28);
    alpha=saturate(max(alpha,max(rgb.r,max(rgb.g,rgb.b))));
    return half4(half3(rgb*shell),half(alpha*shell))*color.a;
}
